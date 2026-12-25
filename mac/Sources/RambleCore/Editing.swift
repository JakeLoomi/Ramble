import Foundation

/// What the language model is told, and whether to believe its answer. The words are in shared/prompts.json.
public enum Editing {
    /// The first of each only tidies, with a prompt of its own. Any other pair joins a layout to a wording.
    static func plain(style: String, tone: String) -> Bool { style == Choices.styles[0] && tone == Choices.tones[0] }

    /// A language means Translate, which only translates. None means Ramble, written in the chosen style and tone.
    public static func prompt(style: String = "As spoken", tone: String = "My tone", language: String? = nil) -> String {
        let which = language != nil ? "Translate" : plain(style: style, tone: tone) ? style : "Rewrite"
        var text = Shared.prompts.prompts[which]!.joined(separator: "\n")
        for half in [Shared.prompts.layouts[style]!, Shared.prompts.tones[tone]!] {
            for (name, lines) in half { text = text.replacingOccurrences(of: "{\(name)}", with: lines.joined(separator: "\n")) }
        }
        for (name, lines) in Shared.prompts.pieces { text = text.replacingOccurrences(of: "{\(name)}", with: lines.joined(separator: "\n")) }
        return language.map { text.replacingOccurrences(of: "{language}", with: $0) } ?? text
    }

    static let words = Pattern(#"\S+"#)
    static let leftovers = Pattern(#"</?transcript>|[ \t]+(?=\r?\n)"#)

    public static func wordCount(_ text: String) -> Int { words.count(in: text) }

    /// Counted in characters, as Chinese, Japanese and Thai have no spaces between words.
    public static func looksLikeATranslation(said: String, translated: String) -> Bool {
        !translated.isEmpty && translated.utf16.count <= said.utf16.count * 6 + 60
    }

    /// The instructions for one request. `spoken` is the language Whisper heard, which only a style or tone needs telling about,
    /// as its examples are mostly in English.
    static func system(style: String, tone: String, language: String?, spoken: String, words: [String], british: Bool = isBritish()) -> String {
        func piece(_ name: String) -> String { Shared.prompts.pieces[name]!.joined(separator: "\n") }
        var text = prompt(style: style, tone: tone, language: language)
        if language == nil && !spoken.isEmpty && !plain(style: style, tone: tone) { text += "\n" + piece("spokenIn").replacingOccurrences(of: "{spoken}", with: spoken) }
        if british && (language ?? spoken).lowercased() == "english" { text += "\n" + piece("britishSpelling") }
        if !words.isEmpty { text += "\n\n" + piece("spellings").replacingOccurrences(of: "{words}", with: words.joined(separator: ", ")) }
        return text
    }

    /// Whisper writes American English whoever is speaking, so this goes by the language and region the Mac is set to.
    static func isBritish(language: String? = Locale.preferredLanguages.first, region: String? = Locale.current.region?.identifier) -> Bool {
        guard let language, let region, language.hasPrefix("en") else { return false }
        return !Shared.app.americanSpelling.contains(region)
    }

    /// The models to try, in order. Translate keeps the quick one for when the others have run out, as it has been tried in fewer languages.
    static func models(for text: String, language: String?) -> [Shared.App.Models.Editor] {
        let able = Shared.app.models.edit.filter { room(for: text, language: language) <= $0.mostTokens ?? .max }
        return language == nil ? able : able.filter { $0.mostTokens == nil } + able.filter { $0.mostTokens != nil }
    }

    /// The longest answer to expect, in tokens.
    static func room(for text: String, language: String?) -> Int {
        let length = text.utf16.count
        return (language == nil ? length / 2 : length) + 150
    }

    static func tidyAnswer(_ answer: String) -> String {
        leftovers.replace(answer, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// An answer to the dictation runs long, and a summary of it runs short.
    public static func looksLikeAnEdit(said: String, edited: String, style: String = "As spoken", tone: String = "My tone") -> Bool {
        looksLikeAnEdit(said: wordCount(said), edited: wordCount(edited), style: style, tone: tone)
    }

    /// Whichever of the style and the tone allows more decides.
    static func looksLikeAnEdit(said: Int, edited: Int, style: String, tone: String) -> Bool {
        let rules = [Shared.app.styles.first { $0.name == style }!, Shared.app.tones.first { $0.name == tone }!]
        let before = Double(said), after = Double(edited)
        let longest = rules.map { before * $0.longest.times + $0.longest.plus }.max()!
        let shortest = rules.map { before * $0.shortest }.min()!
        return after > 0 && after <= longest && (before < 40 || after >= shortest)
    }
}
