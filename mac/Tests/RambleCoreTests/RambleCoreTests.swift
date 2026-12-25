import Foundation
import Testing
@testable import RambleCore

@Suite struct CleanerTests {
    // The same examples as Tests in Ramble.cs.
    @Test(arguments: [
        ("Um, so let's meet Thursday. No, scrap that, Friday.", "So let's meet Friday."),
        ("Let's meet Thursday, no, scrap that, Friday.", "Let's meet Friday."),
        ("let's meet Thursday no scrap that Friday", "Let's meet Friday"),
        ("Let's meet on Thursday, no, on Friday at the office.", "Let's meet on Friday at the office."),
        ("Let's meet Thursday. I mean Friday.", "Let's meet Friday."),
        ("Book a table for four people, actually no, six people at seven.", "Book a table for six people at seven."),
        ("Send it at 2pm, wait, make that 3pm, and copy in Priya.", "Send it at 3pm, and copy in Priya."),
        ("It costs £50, sorry, £60.", "It costs £60."),
        ("Hi Sam. Send it to Mark. Scratch that, send it to Priya tomorrow.", "Hi Sam. Send it to Priya tomorrow."),
        ("Let's go to Nando's, scrap that, Pizza Express.", "Let's go to Pizza Express."),
        ("I think, uh, we should, er, go.", "I think we should go."),
        ("We did it, um. Ahh, then we left.", "We did it. Then we left."),
        ("I I want the the blue one.", "I want the blue one."),
        // Things that must be left alone.
        ("No, I actually really like Thursday.", "No, I actually really like Thursday."),
        ("Don't forget that Friday is a holiday.", "Don't forget that Friday is a holiday."),
        ("We should scrap that idea.", "We should scrap that idea."),
        ("Can you make that Friday?", "Can you make that Friday?"),
        ("Are you free Thursday? No, Friday is better.", "Are you free Thursday? No, Friday is better."),
        ("She works in the ER. He had had enough.", "She works in the ER. He had had enough."),
        ("I have three cats, actually they are lovely.", "I have three cats, actually they are lovely."),
        // Emoji take two places in the text these rules count in.
        ("🎉 Party Thursday, no, Friday 🎉", "🎉 Party Friday 🎉"),
    ])
    func tidies(said: String, wanted: String) { #expect(Cleaner.clean(said, language: "english") == wanted) }

    @Test func leavesOtherLanguagesAlone() { #expect(Cleaner.clean("Er kommt um drei.", language: "german") == "Er kommt um drei.") }
    @Test func copesWithNothing() { #expect(Cleaner.clean("", language: "english") == "" && Cleaner.clean("Um.", language: "english") == "") }
}

@Suite struct EditingTests {
    let long = Array(repeating: "word", count: 100).joined(separator: " ")

    @Test func acceptsAnEdit() { #expect(Editing.looksLikeAnEdit(said: "let's meet thursday no scrap that friday", edited: "Let's meet Friday")) }
    @Test func refusesAnAnswer() {
        #expect(!Editing.looksLikeAnEdit(said: "what is the capital of france", edited: Array(repeating: "word", count: 30).joined(separator: " ")))
        #expect(!Editing.looksLikeAnEdit(said: "hello there", edited: ""))
    }
    @Test func refusesASummary() { #expect(!Editing.looksLikeAnEdit(said: long, edited: "word word word")) }
    @Test func tidiesTheAnswer() { #expect(Editing.tidyAnswer("<transcript>One  \nTwo</transcript>\n") == "One\nTwo") }

    /// Catches the Windows wording changing without this copy.
    @Test func promptMatchesWindows() throws {
        let source = URL(filePath: #filePath).appending(path: "../../../../Ramble.cs").standardizedFileURL
        let windows = try String(contentsOf: source, encoding: .utf8).replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\\r\\n", with: "")
        for line in Editing.prompt.split(separator: "\n") where line.hasPrefix("- ") || line.contains(" -> ") {
            // The second half of this line is a separate piece there.
            for piece in String(line).components(separatedBy: " A plain statement") { #expect(windows.contains(piece), "\(piece)") }
        }
    }
}

@Suite struct SessionTests {
    @Test func startsThenFinishes() {
        var s = Session()
        #expect(s.pressed() == .start && s.mode == .listening)
        #expect(s.pressed() == .finish && s.mode == .busy)
        #expect(s.pressed() == .none && s.cancelled() == .none)
        s.done()
        #expect(s.pressed() == .start)
    }
    @Test func cancels() {
        var s = Session()
        #expect(s.cancelled() == .none)
        _ = s.pressed()
        #expect(s.cancelled() == .cancel && s.mode == .idle)
    }
    @Test func retryWaitsItsTurn() {
        var s = Session()
        _ = s.pressed()
        let tooSoon = s.beginRetry()
        #expect(!tooSoon)
        _ = s.cancelled()
        #expect(s.beginRetry() && s.pressed() == .none)
    }
    @Test func countsDown() {
        #expect(TimeLimit.notice(after: 10) == nil && TimeLimit.notice(after: 581) == "0:19")
        #expect(TimeLimit.notice(after: 700) == "0:00")
    }
}

@Suite struct PasteTests {
    func route(front: Bool = true, ramble: Bool = false, allowed: Bool = true, perApp: Bool = true, password: Bool = false, held: Bool = false) -> PasteRoute {
        .choose(appInFront: front, isRamble: ramble, allowed: allowed, perAppCheck: perApp, passwordField: password, modifiersHeld: held)
    }
    @Test func picksTheRoute() {
        #expect(route() == .straightToApp)
        #expect(route(perApp: false) == .everywhere)
        #expect(route(allowed: false) == .copyOnly)
        #expect(route(front: false) == .copyOnly)
        #expect(route(ramble: true, allowed: false) == .ourselves)
    }
    @Test func neverIntoPasswordsOrOtherShortcuts() {
        #expect(route(password: true) == .copyOnly && route(ramble: true, password: true) == .copyOnly && route(held: true) == .copyOnly)
    }
}

@Suite struct SoundTests {
    @Test func survivesARoundTrip() {
        let sound = Sound(samples: Data([1, 2, 3, 4]))
        #expect(sound.wav.count == 48 && Sound(wav: sound.wav) == sound)
    }
    @Test func skipsExtraSectionsAndUnfinishedFiles() {
        var wav = Sound(samples: Data([1, 2, 3, 4])).wav
        wav.insert(contentsOf: Data("FLLR".utf8) + Data([3, 0, 0, 0, 9, 9, 9, 0]), at: 36)
        #expect(Sound(wav: wav)?.samples == Data([1, 2, 3, 4]))
        var cut = Sound(samples: Data([1, 2, 3, 4, 5])).wav
        cut.replaceSubrange(40..<44, with: [0, 0, 0, 0])
        #expect(Sound(wav: cut)?.samples == Data([1, 2, 3, 4]))
        #expect(Sound(wav: Data("not a recording".utf8)) == nil)
    }
    @Test func spotsSilence() {
        #expect(Sound(samples: Data(count: 400)).isSilent && Sound(samples: Data()).isSilent)
        #expect(!Sound(samples: Data(count: 100) + Data([0, 0x20])).isSilent)
        #expect(!Sound(samples: Data([0, 0x80])).isSilent) // the loudest there is, which has no positive twin
    }
}

/// A pretend Groq. Serialized, as the answers are shared.
@Suite(.serialized) struct GroqTests {
    final class Fake: URLProtocol, @unchecked Sendable {
        nonisolated(unsafe) static var answers: [(status: Int, headers: [String: String], body: String)] = []
        nonisolated(unsafe) static var asked: [(path: String, body: String)] = []

        override class func canInit(with request: URLRequest) -> Bool { true }
        override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
        override func stopLoading() {}
        override func startLoading() {
            var body = Data()
            if let stream = request.httpBodyStream {
                stream.open()
                var buffer = [UInt8](repeating: 0, count: 4096)
                while case let n = stream.read(&buffer, maxLength: buffer.count), n > 0 { body += buffer[..<n] }
            }
            Fake.asked.append((request.url!.path(), String(decoding: body, as: UTF8.self)))
            guard !Fake.answers.isEmpty else {
                client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
                return
            }
            let a = Fake.answers.removeFirst()
            client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: a.status, httpVersion: nil, headerFields: a.headers)!, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data(a.body.utf8))
            client?.urlProtocolDidFinishLoading(self)
        }
    }

    let groq: Groq, recordings: Recordings

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [Fake.self]
        groq = Groq(key: "test", base: URL(string: "https://example.invalid/v1")!, session: URLSession(configuration: config))
        recordings = Recordings(folder: FileManager.default.temporaryDirectory.appending(path: "ramble-test-" + UUID().uuidString))
        Fake.answers = []
        Fake.asked = []
    }

    func record(loud: Bool = true) throws -> URL {
        let file = try recordings.newFile()
        try Sound(samples: Data(repeating: loud ? 0x20 : 0, count: 3200)).wav.write(to: file)
        return file
    }
    let heard = (200, [String: String](), #"{"text":" um so let's meet Thursday no scrap that Friday","language":"english"}"#)
    func edited(_ text: String) -> (Int, [String: String], String) { (200, [:], #"{"choices":[{"message":{"role":"assistant","content":"\#(text)"}}]}"#) }

    @Test func tidiesARecordingAndDeletesIt() async throws {
        Fake.answers = [heard, edited("Let's meet Friday.")]
        #expect(try await recordings.text(from: record(), using: groq) == "Let's meet Friday.")
        #expect(recordings.waiting.isEmpty)
        #expect(Fake.asked.map(\.path) == ["/v1/audio/transcriptions", "/v1/chat/completions"])
        #expect(Fake.asked[0].body.contains("whisper-large-v3\r\n") && Fake.asked[0].body.contains("filename=\"speech.wav\""))
        #expect(Fake.asked[1].body.contains("<transcript>um so"))
    }

    @Test func rulesTakeOverWhenTheEditorIsOut() async throws {
        Fake.answers = [heard, (429, [:], ""), (429, [:], "")]
        #expect(try await recordings.text(from: record(), using: groq) == "So let's meet Friday")
    }

    @Test func rulesTakeOverWhenTheEditorAnswersInstead() async throws {
        Fake.answers = [heard, edited(Array(repeating: "word", count: 60).joined(separator: " "))]
        #expect(try await recordings.text(from: record(), using: groq) == "So let's meet Friday")
    }

    @Test func triesTheSecondModel() async throws {
        Fake.answers = [(429, [:], ""), heard]
        #expect(try await groq.transcribe(Data()).language == "english")
        #expect(Fake.asked[1].body.contains("whisper-large-v3-turbo"))
    }

    @Test func keepsTheRecordingWhenOffline() async throws {
        let file = try record()
        await #expect(throws: URLError.self) { try await recordings.text(from: file, using: groq) }
        #expect(recordings.waiting.map(\.lastPathComponent) == [file.lastPathComponent])
    }

    @Test func retryKeepsWhatItGot() async throws {
        let first = try record(), second = try record()
        #expect(first != second)
        Fake.answers = [heard, edited("Let's meet Friday."), (401, [:], "")]
        let (texts, problem) = await recordings.retryAll(using: groq)
        #expect(texts == ["Let's meet Friday."] && (problem as? GroqError)?.message == "Groq rejected the API key")
        #expect(recordings.waiting.count == 1)
    }

    @Test func silenceIsNeverSent() async throws {
        #expect(try await recordings.text(from: record(loud: false), using: groq) == nil)
        #expect(Fake.asked.isEmpty && recordings.waiting.isEmpty)
    }

    @Test func explainsProblems() async {
        Fake.answers = [(429, ["Retry-After": "61"], "")]
        await #expect(throws: GroqError(message: "Free limit reached, try again in 2 min")) { try await groq.checkKey() }
        Fake.answers = [(400, [:], #"{"error":{"message":"Bad file."}}"#)]
        await #expect(throws: GroqError(message: "Groq says: Bad file")) { try await groq.checkKey() }
        Fake.answers = [(503, [:], "oops")]
        await #expect(throws: GroqError(message: "Groq error 503")) { try await groq.checkKey() }
        #expect(Groq.friendly(URLError(.timedOut)) == "Groq took too long to answer")
    }
}
