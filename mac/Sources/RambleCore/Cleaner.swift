import Foundation

/// The backup editor, for when the language model can't be reached or its free limit is used up. Runs on this Mac using rules.
/// The same rules as `Cleaner` in Ramble.cs: change both together. English only, as "er" and "um" are real words elsewhere.
public enum Cleaner {
    // Not all-capitals, so "ER" the hospital department survives.
    static let fillers = Pattern(#"(?:,?\s*)(?<![\w'-])(?:(?:[Uu]+[hm]+|[Ee]+r+m*|[Aa]+h+|[Hh]m+)(?![\w'-])[\s,.\u2026-]*)+"#)
    static let stutter = Pattern(#"\b(I|a|the|and|to|we|it|in|of|so|but|my|you|he|she|they|if|on|for|with|this)(?:[,\u2026-]*\s+\1\b)+"#, .caseInsensitive)

    static let sorry = #"(?:(?:no|oh|wait|sorry|actually|well|um)[\s,.]+)*"#
    // Throws away what came before.
    static let scrap = Pattern(#"(?:[,.;!?\u2026-]+\s*"# + sorry + #"|\s(?:no|oh|wait|sorry|actually)[\s,.]+"# + sorry + #")(?:scrap|scratch|strike)\s+that\b[\s,.:;-]*"#, .caseInsensitive)
    // Only a correction when it swaps like for like: a day for a day, a number for a number.
    static let swap = Pattern(#"[\s,.;\u2026-]+"# + sorry + #"(?:no|wait|sorry|actually|I mean|or rather|make (?:that|it))[\s,.]+"#, .caseInsensitive)

    static let number = #"(?:[£$€]?\d[\d,.:]*\d|[£$€]?\d)(?:\s?(?:am|pm|%))?|(?:two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|seventeen|eighteen|nineteen|twenty|thirty|forty|fifty|sixty|seventy|eighty|ninety)(?:[- ](?:one|two|three|four|five|six|seven|eight|nine))?(?:\s(?:hundred|thousand|million))?"#
    // For each kind of value: how the new one starts, and how the old one ends (close by, with at most two words after it).
    static let kinds: [(now: Pattern, old: Pattern)] = [
        #"(?:(?:next|this)\s)?(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day|today|tomorrow|tonight"#,
        #"January|February|March|April|June|July|August|September|October|November|December"#,
        number,
    ].map {
        (Pattern(#"^(?:(?:on|at|for|to|in|by|it's|the|maybe|make it|make that|let's say)\s+)*(?<v>"# + $0 + #")(?!\w)"#, .caseInsensitive),
         Pattern(#"(?<!\w)(?<v>"# + $0 + #")(?!\w)(?<tail>(?:\s+[\w']+){0,2})$"#, .caseInsensitive))
    }

    static let named = Pattern(#"^(?<keep>.*\b(?:to|at|for|with|on|in|from|by|the|a|an|my)\s)\S.*$"#, [.caseInsensitive, .dotMatchesLineSeparators])
    static let word = Pattern(#"[\w']+"#)
    static let gaps = Pattern(#"[ \t]{2,}"#)
    static let looseMarks = Pattern(#"\s+([,.!?])"#)
    static let sentenceStart = Pattern(#"(?:^|[.!?]\s+)[a-z]"#)

    public static func clean(_ text: String, language: String) -> String {
        guard language.lowercased().hasPrefix("en") else { return text }
        let original = text as NSString
        var text = fillers.replace(text) { m in
            let start = m.range.location
            let startsSentence = start == 0 || ".!?\n".contains(original.substring(with: NSRange(location: start - 1, length: 1)))
            if startsSentence { return start == 0 ? "" : " " }
            return original.substring(with: m.range).contains(".") ? ". " : " "
        }
        text = correct(stutter.replace(text, with: "$1"))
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

/// A regular expression written the way Ramble.cs writes them, so the two can be compared side by side.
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
