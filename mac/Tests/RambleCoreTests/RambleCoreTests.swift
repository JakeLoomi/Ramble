import Foundation
import Testing
@testable import RambleCore

/// The same examples the Windows app is tested with, from shared/examples.json.
struct Examples: Decodable {
    struct Edit: Decodable, Sendable { let style: String, tone: String, said: String, edited: String, believe: Bool }
    struct Length: Decodable, Sendable { let style: String, tone: String, said: Int, edited: Int, believe: Bool }
    let clean: [[String]], wordForWord: [[String]], leftAlone: [[String]], edits: [Edit], lengths: [Length]
    static let all: Examples = Shared.load("examples")
}

@Suite struct CleanerTests {
    @Test(arguments: Examples.all.clean) func tidies(_ c: [String]) { #expect(Cleaner.clean(c[0], language: "english") == c[1]) }
    @Test(arguments: Examples.all.wordForWord) func onlyDropsTheUms(_ c: [String]) { #expect(Cleaner.clean(c[0], language: "english", exact: true) == c[1]) }
    @Test(arguments: Examples.all.leftAlone) func leavesAlone(_ c: [String]) { #expect(Cleaner.clean(c[0], language: c[1]) == c[0]) }
    @Test func copesWithNothing() { #expect(Cleaner.clean("", language: "english") == "" && Cleaner.clean("Um.", language: "english") == "") }
}

@Suite struct EditingTests {
    @Test(arguments: Examples.all.edits) func judges(_ c: Examples.Edit) { #expect(Editing.looksLikeAnEdit(said: c.said, edited: c.edited, style: c.style, tone: c.tone) == c.believe) }
    @Test(arguments: Examples.all.lengths) func judgesLength(_ c: Examples.Length) { #expect(Editing.looksLikeAnEdit(said: c.said, edited: c.edited, style: c.style, tone: c.tone) == c.believe) }
    @Test func tidiesTheAnswer() { #expect(Editing.tidyAnswer("<transcript>One  \nTwo</transcript>\n") == "One\nTwo") }
    @Test func everyPromptIsComplete() {
        let pairs = Choices.styles.flatMap { style in Choices.tones.map { tone in Editing.prompt(style: style, tone: tone) } }
        let prompts = pairs + [Editing.prompt(language: "Welsh")]
        #expect(pairs.count == 20 && Set(prompts).count == 21)
        #expect(prompts.allSatisfy { !$0.contains("{") && !$0.contains("}") && !$0.contains("\\") })
        #expect(pairs.dropFirst().allSatisfy { $0.contains("Leave nothing out") && $0.contains("- Layout: ") && $0.contains("- Wording: ") })
        #expect(Editing.prompt(style: "Email", tone: "Friendly", language: "Welsh") == Editing.prompt(language: "Welsh"))
    }
    @Test func asSpokenInYourOwnToneOnlyTidies() {
        let plain = Editing.prompt()
        #expect(plain.contains("their wording") && !plain.contains("Wording:") && !plain.contains("Leave nothing out"))
    }
    @Test func myToneKeepsYourWordingInEveryStyle() {
        for style in Choices.styles.dropFirst() {
            let prompt = Editing.prompt(style: style)
            #expect(prompt.contains("Keep their words and their level of formality") && !prompt.contains("Reword every sentence"))
        }
    }
    @Test func britishSpellingGoesByRegion() {
        #expect(Editing.isBritish(language: "en-GB", region: "GB") && Editing.isBritish(language: "en-US", region: "AU"))
        #expect(!Editing.isBritish(language: "en-GB", region: "US") && !Editing.isBritish(language: "fr-FR", region: "FR") && !Editing.isBritish(language: nil, region: "GB"))
        func asks(_ spoken: String, _ language: String?, _ british: Bool = true) -> Bool {
            Editing.system(style: "Email", tone: "My tone", language: language, spoken: spoken, words: [], british: british).contains("The speaker is British")
        }
        #expect(asks("English", nil) && asks("French", "English") && !asks("English", "French") && !asks("French", nil) && !asks("English", nil, false))
    }
    @Test func picksTheModels() {
        let quick = "qwen/qwen3.8-27b", long = String(repeating: "word ", count: 400)
        #expect(Editing.models(for: "hello", language: nil).map(\.name).first == quick && Editing.models(for: "hello", language: "Welsh").map(\.name).last == quick)
        #expect(Editing.models(for: long, language: nil).map(\.name) == ["openai/gpt-oss-120b", "openai/gpt-oss-20b"])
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

    func record(_ writing: Writing = .ramble, loud: Bool = true) throws -> URL {
        let file = try recordings.newFile(writing)
        try Sound(samples: Data(repeating: loud ? 0x20 : 0, count: 3200)).wav.write(to: file)
        return file
    }
    let heard = (200, [String: String](), #"{"text":" um so let's meet Thursday no scrap that Friday","language":"english"}"#)
    func edited(_ text: String, finish: String = "stop") -> (Int, [String: String], String) { (200, [:], #"{"choices":[{"finish_reason":"\#(finish)","message":{"role":"assistant","content":"\#(text)"}}]}"#) }

    @Test func tidiesARecordingAndDeletesIt() async throws {
        Fake.answers = [heard, edited("Let's meet Friday.")]
        #expect(try await recordings.write(record(), using: groq)?.text == "Let's meet Friday.")
        #expect(recordings.waiting.isEmpty)
        #expect(Fake.asked.map(\.path) == ["/v1/audio/transcriptions", "/v1/chat/completions"])
        #expect(Fake.asked[0].body.contains("whisper-large-v3\r\n") && Fake.asked[0].body.contains("filename=\"speech.wav\""))
        #expect(Fake.asked[1].body.contains("<transcript>um so"))
    }

    @Test func rulesTakeOverWhenTheEditorsAreOut() async throws {
        Fake.answers = [heard, (413, [:], ""), (429, [:], ""), (429, [:], "")]
        #expect(try await recordings.write(record(), using: groq)?.text == "So let's meet Friday")
    }

    @Test func theNextModelGetsATryWhenOneIsNoGood() async throws {
        Fake.answers = [heard, edited("Let's", finish: "length"), edited("Let's meet Friday.")]
        #expect(try await recordings.write(record(), using: groq)?.text == "Let's meet Friday.")
        #expect(Fake.asked[1].body.contains("max_completion_tokens") && !Fake.asked[2].body.contains("max_completion_tokens"))
        #expect(Fake.asked[2].body.contains("gpt-oss-120b"))
    }

    @Test func rulesTakeOverWhenTheEditorsAnswerInstead() async throws {
        Fake.answers = [heard] + Array(repeating: edited(Array(repeating: "word", count: 60).joined(separator: " ")), count: 3)
        #expect(try await recordings.write(record(), using: groq)?.text == "So let's meet Friday")
    }

    @Test func triesTheSecondModel() async throws {
        Fake.answers = [(429, [:], ""), heard]
        #expect(try await groq.transcribe(Data()).language == "english")
        #expect(Fake.asked[1].body.contains("whisper-large-v3-turbo"))
    }

    @Test func keepsTheRecordingWhenOffline() async throws {
        let file = try record()
        await #expect(throws: URLError.self) { try await recordings.write(file, using: groq) }
        #expect(recordings.waiting.map(\.lastPathComponent) == [file.lastPathComponent])
    }

    @Test func wordForWordNeverAsksTheEditor() async throws {
        Fake.answers = [heard]
        #expect(try await recordings.write(record(.exact), using: groq)?.text == "So let's meet Thursday no scrap that Friday")
        #expect(Fake.asked.count == 1)
    }

    @Test func translates() async throws {
        Fake.answers = [heard, edited("Quedamos el viernes.", finish: "stop")]
        let written = try await recordings.write(record(.translate), using: groq, language: "Spanish")
        #expect(written == Recordings.Written(text: "Quedamos el viernes."))
        #expect(Fake.asked[1].body.contains("into Spanish"))
    }

    @Test(arguments: [("Quedamos el", "length"), (String(repeating: "palabra ", count: 80), "stop")])
    func neverPassesOffABadTranslation(_ answer: String, _ finish: String) async throws {
        Fake.answers = [heard] + Array(repeating: edited(answer, finish: finish), count: 3)
        let written = try await recordings.write(record(.translate), using: groq, language: "Spanish")
        #expect(written?.untranslated == "the answer didn't look like a translation" && written?.text == "So let's meet Friday")
    }

    @Test func saysWhenTheStyleWasMissed() async throws {
        Fake.answers = [heard, (429, [:], ""), (429, [:], ""), (429, [:], "")]
        let written = try await recordings.write(record(), using: groq, style: "Email")
        #expect(written?.styleless == "Free limit reached. Typed without your style or tone")
    }

    @Test func aToneAloneIsMissedToo() async throws {
        Fake.answers = [heard, (429, [:], ""), (429, [:], ""), (429, [:], "")]
        let written = try await recordings.write(record(), using: groq, tone: "Friendly")
        #expect(written?.styleless == "Free limit reached. Typed without your style or tone")
    }

    @Test func sendsTheTone() async throws {
        Fake.answers = [heard, edited("Let's meet Friday.")]
        _ = try await recordings.write(record(), using: groq, style: "Message", tone: "Professional")
        #expect(Fake.asked[1].body.contains("one block with no blank lines") && Fake.asked[1].body.contains("write to a client or customer"))
    }

    @Test func sendsSpellingsAndTheSpokenLanguage() async throws {
        Fake.answers = [heard, edited("Let's meet Friday.")]
        _ = try await recordings.write(record(), using: groq, style: "Email", words: ["Priya", "Ramble"])
        #expect(Fake.asked[0].body.contains("Glossary: Priya, Ramble."))
        #expect(Fake.asked[1].body.contains("so reply in english") && Fake.asked[1].body.contains("Priya, Ramble"))
    }

    @Test func silenceIsNeverSent() async throws {
        #expect(try await recordings.write(record(loud: false), using: groq) == nil)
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
