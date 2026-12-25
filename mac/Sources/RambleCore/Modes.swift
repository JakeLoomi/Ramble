import Foundation

/// Which shortcut started this dictation: tidied in the chosen style, kept word for word, or translated.
public enum Writing: String, Sendable, CaseIterable { case ramble, exact, translate }

/// The styles, and Translate's languages. Ported from Settings in the Windows app.
public enum Choices {
    public static var styles: [String] { Shared.app.styles.map(\.name) }
    public static var languages: [String] { Shared.app.languages }

    public static func defaultLanguage(preferred: [String] = Locale.preferredLanguages) -> String {
        preferred.first?.hasPrefix("en") == false ? "English" : "Spanish"
    }

    /// The four languages offered while you talk, the last used first.
    public static func recent(used: [String], chosen: String, standard: String = defaultLanguage()) -> [String] {
        var out: [String] = []
        for language in used + [chosen, standard, "English", "Spanish", "French", "German"]
        where languages.contains(language) && !out.contains(language) { out.append(language) }
        return Array(out.prefix(4))
    }

    /// The new list after dictating into a language.
    public static func used(_ language: String, recent: [String]) -> [String] {
        Array(([language] + recent.filter { $0 != language }).prefix(4))
    }

    public static func next(after value: String, in list: [String]) -> String {
        list[((list.firstIndex(of: value) ?? -1) + 1) % list.count]
    }
}
