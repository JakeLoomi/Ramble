import Foundation

public struct Transcript: Sendable, Equatable {
    public var text: String, language: String
    public var model = "", seconds = 0.0
}

public struct GroqError: LocalizedError, Equatable {
    public let message: String
    public init(message: String) { self.message = message }
    public var errorDescription: String? { message }
}

/// Whisper turns speech into text. A language model then edits it into what you meant to say.
public struct Groq: Sendable {
    let key: String, base: URL, session: URLSession, usage: Usage?

    /// `usage` is told what Groq says is left.
    public init(key: String, usage: Usage? = nil, base: URL = Groq.defaultBase, session: URLSession = Groq.privateSession) {
        self.key = key
        self.usage = usage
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

    public func transcribe(_ wav: Data, words: [String] = []) async throws -> Transcript {
        struct Answer: Decodable { let text: String?, language: String? }
        let spellings = Words.prompt(words)
        let (data, used) = try await ask("audio/transcriptions", Shared.app.models.listen, seconds: 120) { model in
            let boundary = "ramble-" + UUID().uuidString
            var body = Data()
            // verbose_json includes the language
            var fields = [("model", model), ("response_format", "verbose_json"), ("temperature", "0")]
            if !spellings.isEmpty { fields.append(("prompt", spellings)) }
            for (name, value) in fields {
                body += Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".utf8)
            }
            body += Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"speech.wav\"\r\nContent-Type: audio/wav\r\n\r\n".utf8)
            body += wav
            body += Data("\r\n--\(boundary)--\r\n".utf8)
            return ("multipart/form-data; boundary=\(boundary)", body)
        }
        let answer = try JSONDecoder().decode(Answer.self, from: data)
        return Transcript(text: (answer.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines), language: answer.language ?? "",
                          model: used, seconds: Double(max(0, wav.count - 44)) / 32000)
    }

    /// Nil when the answer doesn't look like an edit, or a translation, of what was said.
    /// A language means Translate. None means Ramble, written in the style and tone.
    public func edit(_ text: String, words: [String] = [], style: String = "As spoken", tone: String = "My tone", language: String? = nil, spoken: String = "") async throws -> String? {
        struct Message: Codable { let role: String, content: String? }
        struct Question: Encodable { let model: String, temperature = 0, reasoning_effort: String, max_completion_tokens: Int?, messages: [Message] }
        struct Answer: Decodable {
            struct Choice: Decodable { let message: Message, finish_reason: String? }
            let choices: [Choice]
        }
        let system = Editing.system(style: style, tone: tone, language: language, spoken: spoken, words: words)
        var models = Editing.models(for: text, language: language)
        while !models.isEmpty {
            let trying = models
            let (data, used) = try await ask("chat/completions", trying.map(\.name), seconds: language == nil ? 10 : 30) { name in
                let model = trying.first { $0.name == name }!
                let question = Question(
                    model: name, reasoning_effort: language == nil && !Editing.plain(style: style, tone: tone) ? model.styleEffort : model.effort,
                    max_completion_tokens: model.mostTokens.map { _ in Editing.room(for: text, language: language) },
                    messages: [
                        Message(role: "system", content: system),
                        Message(role: "user", content: "<transcript>\(text)</transcript>"),
                    ])
                return ("application/json", try JSONEncoder().encode(question))
            }
            let choice = try JSONDecoder().decode(Answer.self, from: data).choices.first
            let edited = Editing.tidyAnswer(choice?.message.content ?? "")
            let good = language == nil ? Editing.looksLikeAnEdit(said: text, edited: edited, style: style, tone: tone) : Editing.looksLikeATranslation(said: text, translated: edited)
            // One cut off part way must not pass for the whole thing.
            if good && choice?.finish_reason == "stop" { return edited }
            models = Array(models.drop { $0.name != used }.dropFirst()) // the next one may do better
        }
        return nil
    }

    /// Tries each model in turn, as each has its own free daily allowance.
    func ask(_ path: String, _ models: [String], seconds: TimeInterval, body: (String) throws -> (type: String, data: Data)) async throws -> (data: Data, model: String) {
        var problem: GroqError?
        for model in models {
            var request = request(path, seconds: seconds)
            request.httpMethod = "POST"
            let (type, content) = try body(model)
            request.setValue(type, forHTTPHeaderField: "Content-Type")
            request.httpBody = content
            let (data, response) = try await session.data(for: request)
            usage?.note(model, response)
            if response.status == 200 { return (data, model) }
            problem = problem ?? Groq.explain(response, data)
            // Limit reached, model retired or server trouble: the other one may still work.
            if response.status != 429 && response.status != 404 && response.status != 413 && response.status < 500 { break }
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
        if response.status == 401 { return GroqError(message: T("Groq rejected the API key")) }
        if response.status == 429 {
            guard let wait = (response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Retry-After").flatMap(Double.init) else {
                return GroqError(message: T("Free limit reached"))
            }
            return GroqError(message: T("Free limit reached, try again in {0} min", Int((wait / 60).rounded(.up))))
        }
        guard let answer = try? JSONDecoder().decode(Answer.self, from: data) else { return GroqError(message: T("Groq error {0}", response.status)) }
        return GroqError(message: T("Groq says: {0}", answer.error.message.trimmingCharacters(in: CharacterSet(charactersIn: "."))))
    }

    public static func friendly(_ error: Error) -> String {
        switch (error as? URLError)?.code {
        case .timedOut: T("Groq took too long to answer")
        case .some: T("Can't reach Groq. Check your internet connection")
        case nil: error is DecodingError ? T("Groq sent an answer Ramble couldn't read") : error.localizedDescription
        }
    }
}

extension URLResponse {
    var status: Int { (self as? HTTPURLResponse)?.statusCode ?? 0 }
}
