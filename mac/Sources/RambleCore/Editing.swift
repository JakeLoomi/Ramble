import Foundation

/// What the language model is told, and whether to believe its answer. The words are in shared/prompts.json.
public enum Editing {
    /// A language means Translate, which only translates. None means Ramble, written in the chosen style.
    public static func prompt(style: String = "As spoken", language: String? = nil) -> String {
        var text = Shared.prompts.prompts[language == nil ? style : "Translate"]!.joined(separator: "\n")
        for (name, lines) in Shared.prompts.pieces { text = text.replacingOccurrences(of: "{\(name)}", with: lines.joined(separator: "\n")) }
        return language.map { text.replacingOccurrences(of: "{language}", with: $0) } ?? text
    }

    static let words = Pattern(#"\S+"#)
    static let leftovers = Pattern(#"</?transcript>|[ \t]+(?=\r?\n)"#)

    public static func wordCount(_ text: String) -> Int { words.count(in: text) }

    static func tidyAnswer(_ answer: String) -> String {
        leftovers.replace(answer, with: "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// An answer to the dictation runs long, and a summary of it runs short.
    public static func looksLikeAnEdit(said: String, edited: String, style: String = "As spoken") -> Bool {
        looksLikeAnEdit(said: wordCount(said), edited: wordCount(edited), style: style)
    }

    static func looksLikeAnEdit(said: Int, edited: Int, style: String) -> Bool {
        let rule = Shared.app.styles.first { $0.name == style }!
        let before = Double(said), after = Double(edited)
        return after > 0 && after <= before * rule.longest.times + rule.longest.plus && (before < 40 || after >= before * rule.shortest)
    }
}
