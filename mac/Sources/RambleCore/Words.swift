import Foundation

/// Names and terms you want spelled your way, newest first. One per line in words.txt.
public struct Words: Sendable {
    public let file: URL
    public init(file: URL) { self.file = file }

    public func load() -> [String] {
        ((try? String(contentsOf: file, encoding: .utf8)) ?? "").split(whereSeparator: \.isNewline).map(String.init)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    public func save(_ words: [String]) throws {
        // A list that is there but can't be read must not be replaced.
        if FileManager.default.fileExists(atPath: file.path) { _ = try String(contentsOf: file, encoding: .utf8) }
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try words.map { $0 + "\n" }.joined().write(to: file, atomically: true, encoding: .utf8)
    }

    /// The list with a word put first. The same word in other capitals is replaced.
    public static func adding(_ word: String, to words: [String]) -> [String] {
        let tidy = word.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        if tidy.isEmpty { return words }
        return [tidy] + words.filter { $0.caseInsensitiveCompare(tidy) != .orderedSame }
    }

    /// Whisper only reads about 200 tokens of prompt, so the newest words win.
    public static func prompt(_ words: [String]) -> String {
        var list = ""
        for word in words {
            if list.utf16.count + word.utf16.count > 500 { break }
            list += (list.isEmpty ? "" : ", ") + word
        }
        return list.isEmpty ? "" : "Glossary: \(list)."
    }
}
