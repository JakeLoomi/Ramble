import CryptoKit
import Foundation
import Testing
@testable import RambleCore

/// A folder of its own, so no test goes near real data.
private func scratch() -> URL { FileManager.default.temporaryDirectory.appending(path: "ramble-test-" + UUID().uuidString) }

@Suite struct ChoiceTests {
    @Test func offersFourRecentLanguages() {
        #expect(Choices.recent(used: ["Welsh", "Nonsense"], chosen: "Welsh", standard: "Spanish") == ["Welsh", "Spanish", "English", "French"])
        #expect(Choices.used("French", recent: ["Welsh", "Spanish", "English", "French"]) == ["French", "Welsh", "Spanish", "English"])
    }
    @Test func goesRound() {
        #expect(Choices.next(after: "Notes", in: Choices.styles) == "As spoken" && Choices.next(after: "As spoken", in: Choices.styles) == "Email")
    }
    @Test func goesRoundTheTones() {
        #expect(Choices.tones == ["None", "Professional", "Friendly", "Concise"] && Choices.next(after: "Concise", in: Choices.tones) == "None")
    }
    @Test func carriesOverWhatWasSaved() {
        #expect(Choices.saved(style: nil, tone: nil) == ("As spoken", "None"))
        #expect(Choices.saved(style: "Email", tone: nil) == ("Email", "None"))
        #expect(Choices.saved(style: "Concise", tone: nil) == ("As spoken", "Concise"))
        #expect(Choices.saved(style: "Notes", tone: "Friendly") == ("Notes", "Friendly"))
        #expect(Choices.saved(style: "Shouty", tone: "Shouty") == ("As spoken", "None"))
        #expect(Choices.saved(style: "Email", tone: "My tone") == ("Email", "None")) // its name while this was being tested
    }
    @Test func hiddenLabelsShowForOneRecording() {
        var labels = Labels()
        #expect(labels.shown)
        labels.always = false
        #expect(!labels.shown)
        labels.changed()
        #expect(labels.shown && !labels.always)
        labels.started()
        #expect(!labels.shown)
    }
    @Test func keepsTheModeWithTheRecording() throws {
        let recordings = Recordings(folder: scratch())
        for writing in Writing.allCases { #expect(recordings.writing(of: try recordings.newFile(writing)) == writing) }
    }
}

@Suite struct PartTests {
    @Test func cutsAtAQuietMomentNearTheEnd() {
        var parts = Parts()
        #expect(parts.tick(elapsed: 100, peak: 0) == .carryOn && parts.notice(elapsed: 100) == nil)
        #expect(parts.notice(elapsed: 581) == "0:19")
        for _ in 0..<8 { #expect(parts.tick(elapsed: 580, peak: 0) == .carryOn) } // the tick above was quiet too
        #expect(parts.tick(elapsed: 580, peak: 0) == .send)
        #expect(parts.notice(elapsed: 1) == "Saved" && parts.notice(elapsed: 3) == nil)
    }
    @Test func cutsAnywayWhenTimeIsUpAndStopsAfterSix() {
        var parts = Parts()
        for _ in 0..<5 { #expect(parts.tick(elapsed: 600, peak: 9000) == .send) }
        #expect(parts.tick(elapsed: 600, peak: 9000) == .finish)
    }
    @Test func losesNothingBetweenFiles() throws {
        let recordings = Recordings(folder: scratch())
        let first = try Tape(file: recordings.newFile())
        try first.add(Data([1, 0, 2, 0]))
        #expect(Sound(wav: try Data(contentsOf: first.file))?.samples == Data([1, 0, 2, 0])) // as after a crash
        first.close()
        let second = try Tape(file: recordings.newFile())
        try second.add(Data([3, 0]))
        second.close()
        let all = try recordings.waiting.reduce(into: Data()) { $0 += Sound(wav: try Data(contentsOf: $1))!.samples }
        #expect(all.count == 6 && Tape.peak(all) == 3)
        #expect(try Data(contentsOf: second.file) == Sound(samples: Data([3, 0])).wav)
    }
}

@Suite struct SavedTests {
    @Test func countsUsage() {
        let usage = Usage(folder: scratch()), now = Date(timeIntervalSince1970: 1_800_000_000)
        usage.add(Transcript(text: "", language: "", model: "m", seconds: 2), at: now.addingTimeInterval(-25 * 3600))
        usage.add(Transcript(text: "", language: "", model: "m", seconds: 2), at: now.addingTimeInterval(-2 * 3600))
        usage.add(Transcript(text: "", language: "", model: "m", seconds: 110), at: now)
        usage.addTotals(words: 80, seconds: 30)
        usage.addTotals(words: 20, seconds: 30)
        let f = usage.figures(now: now)
        #expect(f.minutes == 2 && f.hourMinutes == 110.0 / 60)
        #expect(f.words == 100 && f.secondsSaved == 90 && f.wordsAMinute == 100)
        #expect(Usage.duration(7500) == "2 hr 5 min" && Usage.minutes(0.4) == "0 min")
    }

    @Test func showsWhatGroqSaysIsLeft() {
        let usage = Usage(folder: scratch()), now = Date(timeIntervalSince1970: 1_800_000_000)
        let first = Shared.app.models.listen[0], second = Shared.app.models.listen[1]
        for model in [first, second] { usage.add(Transcript(text: "", language: "", model: model, seconds: 5), at: now) }
        #expect(usage.left([first, second], now: now) == (198, 200)) // our own log, until Groq has said
        let answer = HTTPURLResponse(url: URL(string: "https://example.invalid")!, statusCode: 429, httpVersion: nil,
                                     headerFields: ["x-ratelimit-limit-requests": "100", "x-ratelimit-remaining-requests": "10"])!
        usage.note(first, answer, at: now)
        #expect(usage.left([first], now: now.addingTimeInterval(1800)) == (12, 100)) // 1 back every 14.4 minutes
        #expect(usage.left([first, second], now: now) == (109, 200))
        #expect(usage.left([first], now: now.addingTimeInterval(3 * 86400)) == (100, 100))
        #expect(usage.figures(now: now).recorded == 91 && usage.figures(now: now).tidyingLeft == 300)
        usage.forgetLimits()
        #expect(usage.left([first], now: now) == (99, 100))
    }

    @Test func keepsNewestFiveHundredEncrypted() throws {
        let key = SymmetricKey(size: .bits256)
        let history = History(file: scratch().appending(path: "history.dat"), key: { key })
        for i in 0..<502 { try history.add("secret \(i)") }
        #expect(try history.load().count == 500 && history.load().first?.text == "secret 501")
        #expect(try Data(contentsOf: history.file).range(of: Data("secret".utf8)) == nil)
    }

    @Test func neverOverwritesAHistoryItCannotOpen() throws {
        let file = scratch().appending(path: "history.dat"), key = SymmetricKey(size: .bits256)
        try History(file: file, key: { key }).add("first")
        let before = try Data(contentsOf: file)
        let stranger = History(file: file, key: { SymmetricKey(size: .bits256) })
        #expect(throws: (any Error).self) { try stranger.add("second") }
        #expect(try Data(contentsOf: file) == before)
    }

    @Test func labelsDays() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let entries = [0, 0, 1, 5].map { History.Entry(date: now.addingTimeInterval(Double(-$0) * 86400), text: "") }
        let days = History.days(entries, now: now)
        #expect(days.map(\.entries.count) == [2, 1, 1] && days.map(\.day).prefix(2) == ["Today", "Yesterday"])
    }

    @Test func keepsTheDictionary() throws {
        let words = Words(file: scratch().appending(path: "words.txt"))
        try words.save(Words.adding("  Priya   Shah ", to: ["priya shah", "Ramble"]))
        #expect(words.load() == ["Priya Shah", "Ramble"])
        #expect(Words.prompt(Array(repeating: String(repeating: "a", count: 300), count: 3)).count < 320)
    }
}

@Suite struct LanguageTests {
    @Test func translatesAndFillsIn() {
        #expect(L.translate("Saved", "es", []) != "Saved")
        #expect(L.translate("Open Ramble ({0})", "de", ["X"]) == "Ramble öffnen (X)")
        #expect(L.translate("Not a known one {0}", "fr", [3]) == "Not a known one 3")
        #expect(L.standard(preferred: ["fr-CA"]) == "fr" && L.standard(preferred: ["ja"]) == "en")
    }
    @Test func macWordsAreInEveryLanguageAndNeverRepeatShared() {
        let mac: L.Words = Shared.load("languages-mac"), shared: L.Words = Shared.load("languages")
        let keys = Set(mac["es"]!.keys)
        #expect(mac.count == 4 && mac.values.allSatisfy { Set($0.keys) == keys })
        #expect(keys.isDisjoint(with: shared["es"]!.keys))
    }
}

@Suite struct UpdateTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private func seen(_ tag: String) -> Updates { Updates(next: now, latest: tag) }

    @Test func comparesVersionsAsNumbers() {
        #expect(seen("v1.10.0").ready(on: true, current: "1.9.0") == "1.10.0")
        #expect(seen("v2.0.0").ready(on: true, current: "1.99.99") == "2.0.0")
        #expect(seen("v1.9.0").ready(on: true, current: "1.10.0") == nil)
    }
    @Test func theNoticeGoesOnceUpdatedOrSwitchedOff() {
        #expect(seen("v1.8.0").ready(on: true, current: "1.7.0") == "1.8.0")
        #expect(seen("v1.8.0").ready(on: true, current: "1.8.0") == nil)
        #expect(seen("v1.8.0").ready(on: false, current: "1.7.0") == nil)
        #expect(seen("v1.8.0").ready(on: true, current: nil) == nil)
    }
    @Test func onlyVAndThreeNumbersIsAVersion() {
        for tag in ["", "1.8.0", "V1.8.0", "v1.8", "v1.8.0.1", "v1.8.0-beta", "v1.8.0\n", " v1.8.0", "v1..0", "v1.8.9999999999", "v\u{0661}.8.0"] {
            #expect(Updates.number(tag) == nil, "\(tag)")
        }
    }
    @Test func asksOnceADayAndNeverWhenOff() {
        #expect(Updates().due(on: true, now: now))
        #expect(!Updates().due(on: false, now: now))
        #expect(seen("v1.8.0").due(on: true, now: now))
        #expect(!seen("v1.8.0").due(on: true, now: now.addingTimeInterval(-60)))
        #expect(seen("v1.8.0").due(on: true, now: now.addingTimeInterval(-2 * 86_400))) // the clock went back
    }
    @Test func aFailureKeepsWhatWasKnownAndWaitsAnHour() {
        let good = seen("v1.8.0").after(Data(#"{"tag_name":"v1.9.0","html_url":"https://example.com"}"#.utf8), now: now)
        #expect(good.latest == "v1.9.0" && good.next == now.addingTimeInterval(86_400))
        for answer in [nil, "", "<html>", "[]", "null", "{", #"{"message":"rate limit"}"#, #"{"tag_name":5}"#, #"{"tag_name":"v9"}"#] as [String?] {
            let after = seen("v1.8.0").after(answer.map { Data($0.utf8) }, now: now)
            #expect(after.latest == "v1.8.0" && after.next == now.addingTimeInterval(3_600), "\(answer ?? "nothing")")
        }
    }
    @Test func forgetsDamagedSavedData() {
        #expect(Updates(next: "soon", latest: 5) == Updates())
        #expect(Updates(next: nil, latest: "http://example.com") == Updates())
    }
}
