import CoreGraphics
import Foundation

/// A single modifier key that can be held on its own to dictate.
public enum ModifierKey: String, CaseIterable, Sendable, Codable {
    case rightOption, rightCommand, rightControl, fn

    public var displayName: String {
        switch self {
        case .rightOption: "Right Option (⌥)"
        case .rightCommand: "Right Command (⌘)"
        case .rightControl: "Right Control (⌃)"
        case .fn: "Fn / Globe"
        }
    }

    /// Virtual key code reported in flagsChanged events.
    public var keyCode: Int64 {
        switch self {
        case .rightOption: 61
        case .rightCommand: 54
        case .rightControl: 62
        case .fn: 63
        }
    }

    /// Device-specific flag bit that is set while this exact key is down.
    var deviceMask: UInt64 {
        switch self {
        case .rightOption: 0x0000_0040  // NX_DEVICERALTKEYMASK
        case .rightCommand: 0x0000_0010  // NX_DEVICERCMDKEYMASK
        case .rightControl: 0x0000_2000  // NX_DEVICERCTLKEYMASK
        case .fn: CGEventFlags.maskSecondaryFn.rawValue
        }
    }
}

/// What the user presses to dictate.
public enum Hotkey: Sendable, Codable, Hashable {
    /// Hold a modifier key on its own.
    case modifier(ModifierKey)
    /// A key plus modifiers, like ⌥-Space. `modifiers` holds CGEventFlags raw bits.
    case combo(keyCode: Int64, modifiers: UInt64)

    public static let optionSpace = Hotkey.combo(keyCode: 49, modifiers: CGEventFlags.maskAlternate.rawValue)
    public static let `default` = Hotkey.modifier(.rightOption)

    /// Presets offered in the UI until a shortcut recorder exists.
    public static let presets: [Hotkey] = ModifierKey.allCases.map(Hotkey.modifier) + [.optionSpace]

    public var displayName: String {
        switch self {
        case .modifier(let key): key.displayName
        case .combo(let code, let mods): KeyNames.symbols(for: mods) + " " + KeyNames.name(for: code)
        }
    }

    /// Compact label for a keycap, e.g. "Right ⌥" or "⌥ Space".
    public var shortName: String {
        switch self {
        case .modifier(.rightOption): "Right ⌥"
        case .modifier(.rightCommand): "Right ⌘"
        case .modifier(.rightControl): "Right ⌃"
        case .modifier(.fn): "fn"
        case .combo: displayName
        }
    }

    /// Stable string for UserDefaults.
    public var storageKey: String {
        switch self {
        case .modifier(let key): "mod:\(key.rawValue)"
        case .combo(let code, let mods): "combo:\(code):\(mods)"
        }
    }

    public init?(storageKey: String) {
        let parts = storageKey.split(separator: ":").map(String.init)
        switch parts.first {
        case "mod" where parts.count == 2:
            guard let key = ModifierKey(rawValue: parts[1]) else { return nil }
            self = .modifier(key)
        case "combo" where parts.count == 3:
            guard let code = Int64(parts[1]), let mods = UInt64(parts[2]) else { return nil }
            self = .combo(keyCode: code, modifiers: mods)
        default:
            return nil
        }
    }
}

/// Hold to talk, or press once to start and again to stop.
public enum ActivationMode: String, CaseIterable, Sendable, Codable {
    case hold, toggle

    public var displayName: String {
        switch self {
        case .hold: "Hold to talk"
        case .toggle: "Press to start, press to stop"
        }
    }
}
