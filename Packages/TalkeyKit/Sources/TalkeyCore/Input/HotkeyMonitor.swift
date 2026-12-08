import CoreGraphics
import Foundation

/// Watches the keyboard with a CGEventTap so the hotkey works in every app.
///
/// Unlike an NSEvent global monitor, a tap can swallow the key (so ⌥-Space doesn't type a
/// stray character) and sees modifier-only presses like Right ⌥ or Fn.
/// Needs Accessibility permission. All callbacks run on the main thread.
public final class HotkeyMonitor: @unchecked Sendable {
    // @unchecked: only touched on the main run loop, where the tap is installed.
    public enum Event: Sendable {
        /// The hotkey went down.
        case pressed
        /// The hotkey came up.
        case released
        /// Another key was typed while a modifier hotkey was held (e.g. ⌥-E for an accent),
        /// so this wasn't meant as dictation.
        case cancelled
        /// Esc was pressed while `interceptsEscape` was on.
        case escape
    }

    /// While true (during a recording), Esc is swallowed and reported as `.escape`.
    public var interceptsEscape = false

    public var hotkey: Hotkey {
        didSet { isDown = false }
    }
    private let handler: @MainActor (Event) -> Void
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var isDown = false

    public init(hotkey: Hotkey, handler: @escaping @MainActor (Event) -> Void) {
        self.hotkey = hotkey
        self.handler = handler
    }

    deinit { stop() }

    public var isRunning: Bool { tap != nil }

    /// Installs the tap. Returns false if Accessibility permission is missing.
    @discardableResult
    public func start() -> Bool {
        guard tap == nil else { return true }
        let mask: CGEventMask =
            (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
            | (1 << CGEventType.flagsChanged.rawValue)
        guard
            let tap = CGEvent.tapCreate(
                tap: .cgSessionEventTap,
                place: .headInsertEventTap,
                options: .defaultTap,
                eventsOfInterest: mask,
                callback: { _, type, event, refcon in
                    guard let refcon else { return Unmanaged.passUnretained(event) }
                    let monitor = Unmanaged<HotkeyMonitor>.fromOpaque(refcon).takeUnretainedValue()
                    return monitor.handle(type: type, event: event)
                },
                userInfo: Unmanaged.passUnretained(self).toOpaque()
            )
        else { return false }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        self.tap = tap
        self.source = source
        return true
    }

    public func stop() {
        if let tap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        tap = nil
        source = nil
        isDown = false
    }

    private func emit(_ event: Event) {
        let handler = self.handler
        MainActor.assumeIsolated { handler(event) }
    }

    /// Returns nil to swallow the event.
    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        // macOS disables slow taps; turn it back on.
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return Unmanaged.passUnretained(event)
        }

        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let flags = event.flags.rawValue

        if interceptsEscape, keyCode == 53, type == .keyDown || type == .keyUp {
            if type == .keyDown { emit(.escape) }
            return nil
        }

        switch hotkey {
        case .modifier(let key):
            if type == .flagsChanged, keyCode == key.keyCode {
                let down = flags & key.deviceMask != 0
                if down != isDown {
                    isDown = down
                    emit(down ? .pressed : .released)
                }
            } else if type == .keyDown, isDown {
                // A real shortcut or accent; let it through and drop the dictation.
                isDown = false
                emit(.cancelled)
            }
            return Unmanaged.passUnretained(event)

        case .combo(let code, let mods):
            guard keyCode == code, type == .keyDown || type == .keyUp else {
                return Unmanaged.passUnretained(event)
            }
            let relevant: UInt64 =
                CGEventFlags.maskCommand.rawValue | CGEventFlags.maskAlternate.rawValue
                | CGEventFlags.maskControl.rawValue | CGEventFlags.maskShift.rawValue
            if type == .keyDown {
                guard flags & relevant == mods & relevant else { return Unmanaged.passUnretained(event) }
                let isRepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
                if !isRepeat, !isDown {
                    isDown = true
                    emit(.pressed)
                }
                return nil
            } else {
                guard isDown else { return Unmanaged.passUnretained(event) }
                isDown = false
                emit(.released)
                return nil
            }
        }
    }
}
