import Testing
@testable import TalkeyCore

struct WordErrorRateTests {
    @Test func identicalIsZero() {
        #expect(WordErrorRate.compute(reference: "Hello, world.", hypothesis: "hello world") == 0)
    }

    @Test func oneSubstitution() {
        #expect(WordErrorRate.compute(reference: "the quick brown fox", hypothesis: "the quick red fox") == 0.25)
    }

    @Test func emptyHypothesisIsAllDeletions() {
        #expect(WordErrorRate.compute(reference: "one two", hypothesis: "") == 1)
    }

    @Test func insertionsCount() {
        #expect(WordErrorRate.compute(reference: "a b", hypothesis: "a x b") == 0.5)
    }

    @Test func keepsApostrophes() {
        #expect(WordErrorRate.normalize("Don't stop!") == ["don't", "stop"])
    }
}
