import Foundation

/// The backup editor, for when the language model can't be reached or its free limit is used up. Runs on this Mac using the rules in
/// shared/rules.json. How they are applied is the same as `Cleaner` in Ramble.cs: change both together. English only, as "er" and "um" are real words elsewhere.
public enum Cleaner {
    static let fillers = Pattern(rule(\.fillers))
    static let stutter = Pattern(rule(\.stutter), .caseInsensitive)
    // Throws away what came before.
    static let scrap = Pattern(rule(\.scrap), .caseInsensitive)
    // Only a correction when it swaps like for like: a day for a day, a number for a number.
    static let swap = Pattern(rule(\.swap), .caseInsensitive)
    // For each kind of value: how the new one starts, and how the old one ends (close by, with at most two words after it).
    static let kinds: [(now: Pattern, old: Pattern)] = Shared.rules.kinds.map {
        (Pattern(rule(\.newValue).replacingOccurrences(of: "{kind}", with: $0), .caseInsensitive),
         Pattern(rule(\.oldValue).replacingOccurrences(of: "{kind}", with: $0), .caseInsensitive))
    }
    static let named = Pattern(rule(\.named), [.caseInsensitive, .dotMatchesLineSeparators])

    private static func rule(_ which: KeyPath<Shared.Rules, String>) -> String {
        Shared.rules[keyPath: which].replacingOccurrences(of: "{sorry}", with: Shared.rules.sorry)
    }

    static let word = Pattern(#"[\w']+"#)
    static let gaps = Pattern(#"[ \t]{2,}"#)
    static let looseMarks = Pattern(#"\s+([,.!?])"#)
    static let sentenceStart = Pattern(#"(?:^|[.!?]\s+)[a-z]"#)

    /// Exact keeps every word but the ums.
    public static func clean(_ text: String, language: String, exact: Bool = false) -> String {
        guard language.lowercased().hasPrefix("en") else { return text }
        let original = text as NSString
        var text = fillers.replace(text) { m in
            let start = m.range.location
            let startsSentence = start == 0 || ".!?\n".contains(original.substring(with: NSRange(location: start - 1, length: 1)))
            if startsSentence { return start == 0 ? "" : " " }
            return original.substring(with: m.range).contains(".") ? ". " : " "
        }
        if !exact { text = correct(stutter.replace(text, with: "$1")) }
        text = gaps.replace(text, with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        text = looseMarks.replace(text, with: "$1")
        let tidy = text as NSString
        return sentenceStart.replace(text) { tidy.substring(with: $0.range).uppercased() }
    }

    static func correct(_ start: String) -> String {
        var text = start as NSString
        var from = 0
        while true {
            let scrapCue = scrap.first(in: text, from: from)?.range, swapCue = swap.first(in: text, from: from)?.range
            let explicit = scrapCue != nil && (swapCue == nil || scrapCue!.location <= swapCue!.location)
            guard let cue = explicit ? scrapCue : swapCue else { return text as String }

            let before = text.substring(to: cue.location), after = text.substring(from: NSMaxRange(cue))
            if let joined = swapLikeForLike(before, after) ?? (explicit ? restart(before, after) : nil) {
                text = joined as NSString
                from = 0 // each pass removes a cue, so this ends
            } else {
                from = cue.location + 1
            }
        }
    }

    /// "for four people" + "six people at seven" -> "for six people at seven"
    static func swapLikeForLike(_ before: String, _ after: String) -> String? {
        let b = before as NSString, a = after as NSString
        for kind in kinds {
            guard let now = kind.now.first(in: a), let old = kind.old.first(in: b) else { continue }
            var rest = a.substring(from: NSMaxRange(now.range))
            let tail = b.substring(with: old.range(withName: "tail"))
            if !tail.isEmpty && !rest.lowercased().hasPrefix(tail.lowercased()) { rest = tail + rest }
            return b.substring(to: old.range.location) + a.substring(with: now.range(withName: "v")) + rest
        }
        return nil
    }

    static func restart(_ before: String, _ after: String) -> String {
        let marks: Set<Character> = [".", "!", "?", "\n"]
        let start = before.lastIndex(where: marks.contains).map(before.index(after:)) ?? before.startIndex
        let sentence = String(before[start...]) as NSString
        var kept = String(before[..<start])
        if !kept.isEmpty { kept += " " }
        let first = after.split(separator: /[.!?]/, omittingEmptySubsequences: false).first.map(String.init) ?? ""
        // A short replacement swaps the last thing named: "go to Nando's" + "Pizza Express".
        if (1...3).contains(word.count(in: first)), let m = named.first(in: sentence) {
            let keep = sentence.substring(with: m.range(withName: "keep"))
            return kept + keep.drop(while: \.isWhitespace) + after
        }
        return kept + after
    }
}

/// A regular expression from shared/rules.json, which also has to work in .NET.
struct Pattern: Sendable {
    let regex: NSRegularExpression

    init(_ pattern: String, _ options: NSRegularExpression.Options = []) {
        regex = try! NSRegularExpression(pattern: pattern, options: options) // all are fixed, and the tests use every one
    }

    func first(in text: NSString, from: Int = 0) -> NSTextCheckingResult? {
        // Transparent, so a look behind can see what comes before `from`.
        regex.firstMatch(in: text as String, options: .withTransparentBounds, range: NSRange(location: from, length: text.length - from))
    }

    func count(in text: String) -> Int {
        regex.numberOfMatches(in: text, range: NSRange(location: 0, length: (text as NSString).length))
    }

    func replace(_ text: String, with template: String) -> String {
        regex.stringByReplacingMatches(in: text, range: NSRange(location: 0, length: (text as NSString).length), withTemplate: template)
    }

    func replace(_ text: String, using swap: (NSTextCheckingResult) -> String) -> String {
        let source = text as NSString
        let result = NSMutableString(string: text)
        for m in regex.matches(in: text, range: NSRange(location: 0, length: source.length)).reversed() {
            result.replaceCharacters(in: m.range, with: swap(m))
        }
        return result as String
    }
}
