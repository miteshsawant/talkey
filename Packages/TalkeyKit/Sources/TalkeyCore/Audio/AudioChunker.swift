import Foundation

/// Splits long recordings for engines with a maximum clip length.
public enum AudioChunker {
    /// Length of the window used to find the quietest place to cut: 100 ms at 16 kHz.
    static let window = 1_600

    /// Splits `samples` into pieces of at most `maxLength` samples. Each cut goes at the quietest
    /// 100 ms window between `minLength` and `maxLength` into the remaining audio, so words are
    /// rarely split. Audio no longer than `maxLength` comes back as one piece.
    public static func split(_ samples: [Float], maxLength: Int, minLength: Int) -> [[Float]] {
        precondition(maxLength > 0 && minLength >= 0 && minLength <= maxLength)
        var pieces: [[Float]] = []
        var start = 0
        while samples.count - start > maxLength {
            let cut = quietestPoint(samples, from: start + minLength, to: start + maxLength)
            pieces.append(Array(samples[start..<cut]))
            start = cut
        }
        if start < samples.count { pieces.append(Array(samples[start...])) }
        return pieces
    }

    /// The middle of the lowest-energy window in `from..<to`, or `to` if the range is too short.
    static func quietestPoint(_ samples: [Float], from: Int, to: Int) -> Int {
        guard to - from >= window else { return to }
        var bestStart = from
        var bestEnergy = Float.infinity
        var windowStart = from
        while windowStart + window <= to {
            var energy: Float = 0
            for i in windowStart..<(windowStart + window) { energy += samples[i] * samples[i] }
            if energy < bestEnergy {
                bestEnergy = energy
                bestStart = windowStart
            }
            windowStart += window / 2
        }
        return bestStart + window / 2
    }
}
