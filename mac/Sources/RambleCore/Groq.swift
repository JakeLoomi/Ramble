import Foundation

public struct Transcript: Sendable, Equatable {
    public var text: String, language: String
}

public struct GroqError: LocalizedError, Equatable {
    public let message: String
    public init(message: String) { self.message = message }
    public var errorDescription: String? { message }
}

/// Whisper turns speech into text. A language model then edits it into what you meant to say.
public struct Groq: Sendable {
    // Each model has its own free daily allowance, so the second in each list doubles it.
    static let listeners = ["whisper-large-v3", "whisper-large-v3-turbo"]
    static let editors = ["openai/gpt-oss-120b", "openai/gpt-oss-20b"]

    let key: String, base: URL, session: URLSession

    public init(key: String, base: URL = Groq.defaultBase, session: URLSession = Groq.privateSession) {
        self.key = key
        self.base = base
        self.session = session
    }

    /// Override to use another server that speaks the same API (also used for testing).
    public static let defaultBase = ProcessInfo.processInfo.environment["RAMBLE_API_BASE"].flatMap(URL.init(string:))
        ?? URL(string: "https://api.groq.com/openai/v1")!

    /// Keeps nothing on disk: no cache, no cookies.
    public static let privateSession = URLSession(configuration: .ephemeral)

    public func checkKey() async throws {
        let (data, response) = try await session.data(for: request("models", seconds: 15))
        if response.status != 200 { throw Groq.explain(response, data) }
    }

    public func transcribe(_ wav: Data) async throws -> Transcript {
        struct Answer: Decodable { let text: String?, language: String? }
        let data = try await ask("audio/transcriptions", Groq.listeners, seconds: 120) { model in
            let boundary = "ramble-" + UUID().uuidString
            var body = Data()
            // verbose_json includes the language
            for (name, value) in [("model", model), ("response_format", "verbose_json"), ("temperature", "0")] {
                body += Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".utf8)
            }
            body += Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"speech.wav\"\r\nContent-Type: audio/wav\r\n\r\n".utf8)
            body += wav
            body += Data("\r\n--\(boundary)--\r\n".utf8)
            return ("multipart/form-data; boundary=\(boundary)", body)
        }
        let answer = try JSONDecoder().decode(Answer.self, from: data)
        return Transcript(text: (answer.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines), language: answer.language ?? "")
    }

    /// Nil when the answer doesn't look like an edit of what was said.
    public func edit(_ text: String) async throws -> String? {
        struct Message: Codable { let role: String, content: String? }
        struct Question: Encodable { let model: String, temperature = 0, reasoning_effort: String, messages: [Message] }
        struct Answer: Decodable {
            struct Choice: Decodable { let message: Message }
            let choices: [Choice]
        }
        let data = try await ask("chat/completions", Groq.editors, seconds: 10) { model in
            // The smaller model mixes up "Thursday no scrap that Friday" unless it thinks for longer.
            let question = Question(model: model, reasoning_effort: model == Groq.editors[0] ? "low" : "medium", messages: [
                Message(role: "system", content: Editing.prompt),
                Message(role: "user", content: "<transcript>\(text)</transcript>"),
            ])
            return ("application/json", try JSONEncoder().encode(question))
        }
        let edited = Editing.tidyAnswer(try JSONDecoder().decode(Answer.self, from: data).choices.first?.message.content ?? "")
        return Editing.looksLikeAnEdit(said: text, edited: edited) ? edited : nil
    }

    /// Tries each model in turn.
    func ask(_ path: String, _ models: [String], seconds: TimeInterval, body: (String) throws -> (type: String, data: Data)) async throws -> Data {
        var problem: GroqError?
        for model in models {
            var request = request(path, seconds: seconds)
            request.httpMethod = "POST"
            let (type, content) = try body(model)
            request.setValue(type, forHTTPHeaderField: "Content-Type")
            request.httpBody = content
            let (data, response) = try await session.data(for: request)
            if response.status == 200 { return data }
            problem = problem ?? Groq.explain(response, data)
            // Limit reached, model retired or server trouble: the other one may still work.
            if response.status != 429 && response.status != 404 && response.status < 500 { break }
        }
        throw problem!
    }

    func request(_ path: String, seconds: TimeInterval) -> URLRequest {
        var request = URLRequest(url: base.appending(path: path), timeoutInterval: seconds)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        return request
    }

    static func explain(_ response: URLResponse, _ data: Data) -> GroqError {
        struct Answer: Decodable {
            struct Problem: Decodable { let message: String }
            let error: Problem
        }
        if response.status == 401 { return GroqError(message: "Groq rejected the API key") }
        if response.status == 429 {
            guard let wait = (response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Retry-After").flatMap(Double.init) else {
                return GroqError(message: "Free limit reached")
            }
            return GroqError(message: "Free limit reached, try again in \(Int((wait / 60).rounded(.up))) min")
        }
        guard let answer = try? JSONDecoder().decode(Answer.self, from: data) else { return GroqError(message: "Groq error \(response.status)") }
        return GroqError(message: "Groq says: " + answer.error.message.trimmingCharacters(in: CharacterSet(charactersIn: ".")))
    }

    public static func friendly(_ error: Error) -> String {
        switch (error as? URLError)?.code {
        case .timedOut: "Groq took too long to answer"
        case .some: "Can't reach Groq. Check your internet connection"
        case nil: error is DecodingError ? "Groq sent an answer Ramble couldn't read" : error.localizedDescription
        }
    }
}

extension URLResponse {
    var status: Int { (self as? HTTPURLResponse)?.statusCode ?? 0 }
}
