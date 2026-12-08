import Testing
@testable import TalkeyCore

struct HotkeyTests {
    @Test func storageRoundTrip() {
        for hotkey in Hotkey.presets {
            #expect(Hotkey(storageKey: hotkey.storageKey) == hotkey)
        }
    }

    @Test func rejectsGarbage() {
        #expect(Hotkey(storageKey: "mod:nope") == nil)
        #expect(Hotkey(storageKey: "combo:x:1") == nil)
        #expect(Hotkey(storageKey: "") == nil)
    }

    @Test func defaultIsRightOption() {
        #expect(Hotkey.default == .modifier(.rightOption))
    }
}
