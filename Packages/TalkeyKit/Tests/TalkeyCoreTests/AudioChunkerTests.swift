import Foundation
import Testing
@testable import TalkeyCore

@Suite struct AudioChunkerTests {
    @Test func shortAudioIsOnePiece() {
        let samples = [Float](repeating: 0.5, count: 1_000)
        #expect(AudioChunker.split(samples, maxLength: 1_000, minLength: 500).map(\.count) == [1_000])
    }

    @Test func emptyAudioHasNoPieces() {
        #expect(AudioChunker.split([], maxLength: 1_000, minLength: 500).isEmpty)
    }

    @Test func cutsAtTheQuietPart() {
        // Loud audio with a silent stretch at 30,000..<33,200.
        var samples = [Float](repeating: 0.5, count: 60_000)
        for i in 30_000..<33_200 { samples[i] = 0 }
        let pieces = AudioChunker.split(samples, maxLength: 40_000, minLength: 20_000)
        #expect(pieces.count == 2)
        #expect((30_000...33_200).contains(pieces[0].count))
        #expect(pieces.map(\.count).reduce(0, +) == samples.count)
    }

    @Test func everyPieceFitsTheLimit() {
        let samples = (0..<200_000).map { Float(sin(Double($0) / 37)) }
        let pieces = AudioChunker.split(samples, maxLength: 48_000, minLength: 32_000)
        #expect(pieces.allSatisfy { $0.count <= 48_000 })
        #expect(Array(pieces.joined()) == samples)
    }
}
