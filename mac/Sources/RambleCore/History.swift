import CryptoKit
import Foundation

/// Past dictations, newest first. One file, encrypted, that stays on this Mac.
public struct History: Sendable {
    public struct Entry: Codable, Sendable, Equatable, Identifiable {
        public var id = UUID()
        public var date: Date, text: String

        public init(date: Date, text: String) { self.date = date; self.text = text }
    }

    static let most = 500
    public let file: URL
    private let key: @Sendable () throws -> SymmetricKey

    public init(file: URL, key: @escaping @Sendable () throws -> SymmetricKey) {
        self.file = file
        self.key = key
    }

    /// Throws if the file is there but can't be read or decrypted, so that `add` never replaces a history it couldn't open.
    public func load() throws -> [Entry] {
        guard FileManager.default.fileExists(atPath: file.path) else { return [] }
        let box = try AES.GCM.SealedBox(combined: Data(contentsOf: file))
        return try JSONDecoder().decode([Entry].self, from: AES.GCM.open(box, using: key()))
    }

    public func add(_ text: String, at date: Date = Date()) throws {
        var all = try load()
        all.insert(Entry(date: date, text: text), at: 0)
        let sealed = try AES.GCM.seal(JSONEncoder().encode(Array(all.prefix(Self.most))), using: key())
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try sealed.combined!.write(to: file, options: .atomic)
    }

    public func clear() throws {
        if FileManager.default.fileExists(atPath: file.path) { try FileManager.default.removeItem(at: file) }
    }

    /// Entries under "Today", "Yesterday" or the date.
    public static func days(_ all: [Entry], now: Date = Date(), calendar: Calendar = .current) -> [(day: String, entries: [Entry])] {
        var out: [(day: String, entries: [Entry])] = []
        var last: Date?
        let today = calendar.startOfDay(for: now)
        for entry in all {
            let day = calendar.startOfDay(for: entry.date)
            if day != last {
                let label = day == today ? T("Today")
                    : day == calendar.date(byAdding: .day, value: -1, to: today) ? T("Yesterday")
                    : day.formatted(Date.FormatStyle(date: .complete, time: .omitted, locale: L.locale, calendar: calendar, timeZone: calendar.timeZone))
                out.append((label, []))
                last = day
            }
            out[out.count - 1].entries.append(entry)
        }
        return out
    }
}
