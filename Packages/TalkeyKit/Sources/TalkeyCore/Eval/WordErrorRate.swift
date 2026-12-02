import Foundation

/// Word error rate between a reference transcript and a hypothesis.
public enum WordErrorRate {
    /// Lowercases, drops punctuation and collapses whitespace so WER compares words only.
    public static func normalize(_ text: String) -> [String] {
        let lowered = text.lowercased()
        let kept = lowered.unicodeScalars.map { scalar -> Character in
            if CharacterSet.letters.contains(scalar) || CharacterSet.decimalDigits.contains(scalar)
                || scalar == "'"
            {
                return Character(scalar)
            }
            return " "
        }
        return String(kept).split(whereSeparator: \.isWhitespace).map(String.init)
    }

    /// Word-level edit distance divided by the reference length (0 = perfect).
    public static func compute(reference: String, hypothesis: String) -> Double {
        let ref = normalize(reference)
        let hyp = normalize(hypothesis)
        if ref.isEmpty { return hyp.isEmpty ? 0 : 1 }

        var previous = Array(0...hyp.count)
        var current = [Int](repeating: 0, count: hyp.count + 1)
        for i in 1...ref.count {
            current[0] = i
            for j in hyp.indices.map({ $0 + 1 }) {
                let cost = ref[i - 1] == hyp[j - 1] ? 0 : 1
                current[j] = min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost)
            }
            swap(&previous, &current)
        }
        return Double(previous[hyp.count]) / Double(ref.count)
    }
}
