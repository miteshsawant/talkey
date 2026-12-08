import Foundation

/// Rule-based cleanup applied to every transcript before it is inserted. No model involved.
public struct TextPostProcessor: Sendable {
    public struct Replacement: Sendable, Codable, Hashable {
        public var heard: String
        public var written: String
        public init(heard: String, written: String) {
            self.heard = heard
            self.written = written
        }
    }

    public var removeFillers: Bool
    /// Words the user wants spelled their way ("Talkey", "Priya"). Near-misses are corrected.
    public var customWords: [String]
    /// Exact phrase swaps ("talk key" → "Talkey").
    public var replacements: [Replacement]
    /// "new line", "new paragraph" become line breaks.
    public var spokenCommands: Bool

    public init(
        removeFillers: Bool = true, customWords: [String] = [], replacements: [Replacement] = [],
        spokenCommands: Bool = true
    ) {
        self.removeFillers = removeFillers
        self.customWords = customWords
        self.replacements = replacements
        self.spokenCommands = spokenCommands
    }

    /// What the user asked for, beyond plain text.
    public enum Command: Equatable, Sendable {
        /// Insert this text.
        case insert(String)
        /// "Scratch that": remove the previous insertion.
        case scratchThat
    }

    static let fillers: Set<String> = ["um", "umm", "uh", "uhh", "er", "erm", "ah", "hmm", "mm"]

    public func process(_ raw: String) -> Command {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if spokenCommands, Self.isScratchThat(text) { return .scratchThat }

        for r in replacements where !r.heard.isEmpty {
            text = Self.replaceWords(r.heard, with: r.written, in: text)
        }
        if removeFillers { text = Self.removeFillerWords(text) }
        if !customWords.isEmpty { text = Self.correct(text, toward: customWords) }
        if spokenCommands { text = Self.applyLineBreaks(text) }
        return .insert(text.trimmingCharacters(in: .whitespaces))
    }

    // MARK: Rules

    static func isScratchThat(_ text: String) -> Bool {
        let words = WordErrorRate.normalize(text)
        return words == ["scratch", "that"] || words == ["delete", "that"]
    }

    /// Case-insensitive, whole-word phrase replacement.
    static func replaceWords(_ phrase: String, with replacement: String, in text: String) -> String {
        let escaped = NSRegularExpression.escapedPattern(for: phrase)
        guard let regex = try? NSRegularExpression(pattern: "\\b\(escaped)\\b", options: [.caseInsensitive]) else {
            return text
        }
        let template = NSRegularExpression.escapedTemplate(for: replacement)
        return regex.stringByReplacingMatches(
            in: text, range: NSRange(text.startIndex..., in: text), withTemplate: template)
    }

    static func removeFillerWords(_ text: String) -> String {
        // "um," / "Uh..." and the comma or ellipsis that often follows.
        let alternation = fillers.sorted { $0.count > $1.count }.joined(separator: "|")
        guard
            let regex = try? NSRegularExpression(
                pattern: "\\b(\(alternation))\\b[,.…]*\\s*", options: [.caseInsensitive])
        else { return text }
        var out = regex.stringByReplacingMatches(
            in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "")
        out = out.replacingOccurrences(of: "  ", with: " ").trimmingCharacters(in: .whitespaces)
        // Re-capitalize if the sentence started with a filler.
        if let first = out.first, first.isLowercase, let rawFirst = text.trimmingCharacters(in: .whitespaces).first,
            rawFirst.isUppercase
        {
            out = first.uppercased() + out.dropFirst()
        }
        return out
    }

    /// Swaps words that are a near-miss for a custom word ("Talky" → "Talkey", "talkey" → "Talkey").
    static func correct(_ text: String, toward words: [String]) -> String {
        let targets = words.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard !targets.isEmpty else { return text }
        var result = ""
        var token = ""
        func flush() {
            guard !token.isEmpty else { return }
            result += best(for: token, in: targets) ?? token
            token = ""
        }
        for ch in text {
            if ch.isLetter || ch.isNumber || ch == "'" {
                token.append(ch)
            } else {
                flush()
                result.append(ch)
            }
        }
        flush()
        return result
    }

    private static func best(for token: String, in targets: [String]) -> String? {
        let lower = token.lowercased()
        var bestMatch: (String, Int)?
        for target in targets where !target.contains(" ") {
            let t = target.lowercased()
            if t == lower { return target }  // fix casing
            // Only fuzzy-match words long enough to be distinctive, starting with the same letter.
            guard t.count >= 4, lower.count >= 3, t.first == lower.first else { continue }
            let distance = levenshtein(lower, t)
            let allowed = t.count >= 7 ? 2 : 1
            if distance <= allowed, distance < (bestMatch?.1 ?? .max) {
                bestMatch = (target, distance)
            }
        }
        return bestMatch?.0
    }

    static func levenshtein(_ a: String, _ b: String) -> Int {
        let a = Array(a), b = Array(b)
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var prev = Array(0...b.count)
        var cur = [Int](repeating: 0, count: b.count + 1)
        for i in 1...a.count {
            cur[0] = i
            for j in 1...b.count {
                cur[j] = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1))
            }
            swap(&prev, &cur)
        }
        return prev[b.count]
    }

    static func applyLineBreaks(_ text: String) -> String {
        var out = text
        for (phrase, value) in [("new paragraph", "\n\n"), ("new line", "\n")] {
            guard
                let regex = try? NSRegularExpression(
                    pattern: "[,.]?\\s*\\b\(phrase)\\b[,.]?\\s*", options: [.caseInsensitive])
            else { continue }
            out = regex.stringByReplacingMatches(
                in: out, range: NSRange(out.startIndex..., in: out), withTemplate: value)
        }
        return out
    }
}
