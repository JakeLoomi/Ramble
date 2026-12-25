import Foundation

/// A local tally of what Groq counts: requests, and audio at a minimum of 10 seconds each, over the last 24 hours.
/// The files are laid out as on Windows.
public struct Usage: Sendable {
    public let folder: URL
    public init(folder: URL) { self.folder = folder }

    private static var models: Int { Shared.app.models.listen.count }
    public static var mostMinutes: Int { Shared.app.groqLimits.minutesADay * models }
    public static var mostMinutesAnHour: Int { Shared.app.groqLimits.minutesAnHour * models }

    /// Parts of a long dictation finish on different threads.
    private static let lock = NSLock()
    private var log: URL { folder.appending(path: "usage.csv") }
    private var limitsFile: URL { folder.appending(path: "limits.csv") }
    private var totalsFile: URL { folder.appending(path: "totals.txt") }
    private static var stamp: Date.ISO8601FormatStyle { Date.ISO8601FormatStyle().year().month().day().time(includingFractionalSeconds: false) }

    private var lines: [String] { Self.lines(of: log) }

    private static func lines(of file: URL) -> [String] {
        ((try? String(contentsOf: file, encoding: .utf8)) ?? "").split(whereSeparator: \.isNewline).map(String.init)
    }

    private static func recent(_ lines: [String], _ now: Date, hours: Double) -> [String] {
        lines.filter { line in
            guard let first = line.split(separator: ",").first, let when = try? stamp.parse(String(first)) else { return false }
            return when > now.addingTimeInterval(-hours * 3600)
        }
    }

    /// A missed tally must never cost you your words, so these ignore problems.
    public func add(_ heard: Transcript, at now: Date = Date()) {
        Self.lock.withLock {
            var kept = Self.recent(lines, now, hours: 24)
            kept.append("\(Self.stamp.format(now)),\(heard.model),\(String(format: "%.1f", heard.seconds))")
            try? save(kept.joined(separator: "\n") + "\n", to: log)
        }
    }

    public func addTotals(words: Int, seconds: Double) {
        Self.lock.withLock {
            let before = totals
            try? save("\(before.words + words),\(String(format: "%.1f", before.seconds + seconds))", to: totalsFile)
        }
    }

    /// Every answer from Groq says how many requests that model has left, wherever they were used.
    func note(_ model: String, _ response: URLResponse, at now: Date = Date()) {
        func header(_ name: String) -> Int? { (response as? HTTPURLResponse)?.value(forHTTPHeaderField: name).flatMap { Int($0) } }
        guard let most = header("x-ratelimit-limit-requests"), let left = header("x-ratelimit-remaining-requests") else { return }
        Self.lock.withLock {
            let others = Self.lines(of: limitsFile).filter { !$0.hasPrefix(model + ",") }
            try? save((others + ["\(model),\(most),\(left),\(Self.stamp.format(now))"]).joined(separator: "\n") + "\n", to: limitsFile)
        }
    }

    /// Another key may be another account.
    public func forgetLimits() { Self.lock.withLock { try? FileManager.default.removeItem(at: limitsFile) } }

    /// Groq gives requests back evenly, a full allowance every 24 hours. Until it has told us about a model, go by our own log.
    func left(_ models: [String], now: Date) -> (left: Int, most: Int) {
        let limits = Self.lines(of: limitsFile), log = Self.recent(lines, now, hours: 24)
        return models.reduce((0, 0)) { sum, model in
            var most = Shared.app.groqLimits.requestsADay
            var still = Double(most - log.count { $0.split(separator: ",").dropFirst().first.map(String.init) == model })
            let p = (limits.last { $0.hasPrefix(model + ",") } ?? "").split(separator: ",").map(String.init)
            if p.count == 4, let limit = Int(p[1]), let some = Int(p[2]), let when = try? Self.stamp.parse(p[3]) {
                most = limit
                still = Double(some) + max(0, now.timeIntervalSince(when) / 86400) * Double(limit)
            }
            return (sum.0 + Int(max(0, min(Double(most), still))), sum.1 + most)
        }
    }

    private func save(_ text: String, to file: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try text.write(to: file, atomically: true, encoding: .utf8)
    }

    public func read(hours: Double, now: Date = Date()) -> (requests: Int, minutes: Double) {
        let found = Self.recent(lines, now, hours: hours)
        let seconds = found.reduce(0.0) { sum, line in
            sum + (line.split(separator: ",").last.flatMap { Double($0) }.map { max(Shared.app.groqLimits.shortestSeconds, $0) } ?? 0)
        }
        return (found.count, seconds / 60)
    }

    /// Words and seconds dictated since you started.
    public var totals: (words: Int, seconds: Double) {
        let p = ((try? String(contentsOf: totalsFile, encoding: .utf8)) ?? "").split(separator: ",")
        guard p.count == 2, let words = Int(p[0]), let seconds = Double(p[1].trimmingCharacters(in: .whitespacesAndNewlines)) else { return (0, 0) }
        return (words, seconds)
    }

    /// What Home and Limits show.
    public struct Figures: Sendable, Equatable {
        /// Requests left today, for recordings and for AI tidying.
        public var recordingsLeft = 0, mostRecordings = 0, tidyingLeft = 0, mostTidying = 0
        /// Today's minutes, and this hour's.
        public var minutes = 0.0, hourMinutes = 0.0
        /// Since you started.
        public var words = 0, seconds = 0.0

        public init() {}

        public var recorded: Int { mostRecordings - recordingsLeft }
        public var tidied: Int { mostTidying - tidyingLeft }
        public var minutesLeft: Double { max(0, Double(Usage.mostMinutes) - minutes) }
        /// Never promises more this hour than the day has left.
        public var minutesLeftThisHour: Double { min(minutesLeft, max(0, Double(Usage.mostMinutesAnHour) - hourMinutes)) }
        /// 0 to 1.
        public var used: Double { min(1, max(Double(recorded) / Double(max(1, mostRecordings)), minutes / Double(Usage.mostMinutes))) }
        /// Most people type about 40 words a minute.
        public var secondsSaved: Double { max(0, Double(words) / 40 * 60 - seconds) }
        public var wordsAMinute: Int { seconds < 1 ? 0 : Int((Double(words) / (seconds / 60)).rounded()) }
    }

    public func figures(now: Date = Date()) -> Figures {
        var f = Figures()
        (f.recordingsLeft, f.mostRecordings) = left(Shared.app.models.listen, now: now)
        (f.tidyingLeft, f.mostTidying) = left(Shared.app.models.edit.map(\.name), now: now)
        (f.minutes, f.hourMinutes) = (read(hours: 24, now: now).minutes, read(hours: 1, now: now).minutes)
        (f.words, f.seconds) = totals
        return f
    }

    /// "2 hr 5 min", "3 min" or "20 sec".
    public static func duration(_ seconds: Double) -> String {
        let t = Int(seconds), hours = t / 3600, minutes = t / 60 % 60
        if hours >= 1 { return minutes == 0 ? T("{0} hr", hours) : T("{0} hr {1} min", hours, minutes) }
        return t >= 60 ? T("{0} min", minutes) : T("{0} sec", t)
    }

    public static func minutes(_ minutes: Double) -> String { minutes < 1 ? T("{0} min", 0) : duration(minutes.rounded(.down) * 60) }
}
