import Foundation
import Synchronization

/// The app's own words. The English text is the key, and shared/languages.json holds the rest, with Mac-only words in languages-mac.json.
public enum L {
    typealias Words = [String: [String: String]]

    static let all: Words = (Shared.load("languages") as Words).merging(Shared.load("languages-mac") as Words) { $0.merging($1) { $1 } }
    private static let current = Mutex("en")

    public static var code: String {
        get { current.withLock { $0 } }
        set { current.withLock { $0 = newValue } }
    }

    /// For dates and numbers. Your own regional format is kept when it matches.
    public static var locale: Locale { locale(code) }

    static func locale(_ code: String) -> Locale {
        if Locale.current.language.languageCode?.identifier == code { return .current }
        return Locale(identifier: Shared.app.appLanguages.first { $0.code == code }?.culture ?? "en-US")
    }

    /// The app language closest to what the Mac is set to.
    public static func standard(preferred: [String] = Locale.preferredLanguages) -> String {
        let own = String(preferred.first?.prefix(2) ?? "en")
        return Shared.app.appLanguages.contains { $0.code == own } ? own : "en"
    }

    static func translate(_ english: String, _ code: String, _ args: [any Sendable]) -> String {
        var text = all[code]?[english] ?? english
        for (i, value) in args.enumerated() {
            text = text.replacingOccurrences(of: "{\(i)}", with: "\(value)")
        }
        return text
    }
}

/// The words for `english` in the app language, with {0}, {1} and so on filled in.
public func T(_ english: String, _ args: any Sendable...) -> String { L.translate(english, L.code, args) }
