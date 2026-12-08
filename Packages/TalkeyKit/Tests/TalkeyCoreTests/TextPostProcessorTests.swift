import Testing
@testable import TalkeyCore

struct TextPostProcessorTests {
    @Test func removesFillers() {
        let p = TextPostProcessor()
        #expect(p.process("Um, I think, uh, we should go.") == .insert("I think, we should go."))
    }

    @Test func keepsFillersWhenOff() {
        let p = TextPostProcessor(removeFillers: false)
        #expect(p.process("um hello") == .insert("um hello"))
    }

    @Test func correctsCustomWords() {
        let p = TextPostProcessor(customWords: ["Talkey"])
        #expect(p.process("Hello from Talky.") == .insert("Hello from Talkey."))
        #expect(p.process("hello from talkey") == .insert("hello from Talkey"))
        #expect(p.process("Take it") == .insert("Take it"))
    }

    @Test func appliesReplacements() {
        let p = TextPostProcessor(replacements: [.init(heard: "talk key", written: "Talkey")])
        #expect(p.process("open Talk Key now") == .insert("open Talkey now"))
    }

    @Test func scratchThat() {
        #expect(TextPostProcessor().process("Scratch that.") == .scratchThat)
        #expect(TextPostProcessor(spokenCommands: false).process("scratch that") == .insert("scratch that"))
    }

    @Test func newLine() {
        #expect(TextPostProcessor().process("Hi Sam, new line thanks") == .insert("Hi Sam\nthanks"))
    }

    @Test func levenshtein() {
        #expect(TextPostProcessor.levenshtein("talky", "talkey") == 1)
        #expect(TextPostProcessor.levenshtein("", "abc") == 3)
    }
}

struct CleanupPromptTests {
    @Test func rendersPlaceholder() {
        let p = CleanupPrompt(name: "x", instructions: "Fix: ${output}")
        #expect(p.render("hi") == "Fix: hi")
    }

    @Test func appendsWithoutPlaceholder() {
        let p = CleanupPrompt(name: "x", instructions: "Fix this")
        #expect(p.render("hi") == "Fix this\n\nhi")
    }

    @Test func defaultsHavePlaceholder() {
        #expect(CleanupPrompt.defaults.allSatisfy { $0.instructions.contains("${output}") })
    }
}
