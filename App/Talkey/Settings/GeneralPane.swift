import SwiftUI
import TalkeyCore

struct GeneralPane: View {
    let controller: DictationController
    @Bindable private var settings = SettingsStore.shared
    @State private var inputs: [AudioDevice] = AudioDevices.inputs()
    @State private var outputs: [AudioDevice] = AudioDevices.outputs()

    var body: some View {
        Form {
            if !controller.hasAccessibility {
                Section {
                    SettingRow(
                        title: "Accessibility access needed",
                        detail: "Lets Talkey notice the dictation key in any app and paste your words."
                    ) {
                        Button("Grant Access…") { controller.requestAccessibility() }
                            .buttonStyle(.borderedProminent)
                    }
                    .settingAnchor("general.accessibility")
                }
            }

            Section {
                SettingRow(title: "Dictation key", detail: settings.mode == .hold ? "Hold to talk, release to insert" : "Press to start, press again to insert") {
                    ShortcutRecorder(
                        hotkey: Binding(get: { settings.hotkey }, set: { settings.hotkey = $0 ?? .default }),
                        defaultHotkey: .default, controller: controller)
                }
                .settingAnchor("general.hotkey")
                Picker(selection: $settings.mode) {
                    ForEach(ActivationMode.allCases, id: \.self) { Text($0.displayName).tag($0) }
                } label: {
                    Text("Behavior")
                }
                .settingAnchor("general.mode")
                if settings.mode == .hold {
                    Toggle(isOn: $settings.doubleTapToLock) {
                        Text("Double-tap to lock")
                        Text("Hands-free until you press the key again")
                    }
                    .settingAnchor("general.doubleTap")
                }
                SettingRow(title: "Cancel", detail: "Stops a recording without inserting anything") {
                    Text("Esc").padding(.horizontal, 8).padding(.vertical, 2)
                        .background(.quaternary, in: .rect(cornerRadius: 5))
                }
                .settingAnchor("general.cancel")
                if settings.hotkey == .modifier(.fn) {
                    Text("Turn off the Fn shortcut for macOS Dictation in System Settings › Keyboard, or both will start.")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }

            Section("Audio") {
                Picker(selection: $settings.microphoneUID) {
                    Text("System default").tag(String?.none)
                    ForEach(inputs) { Text($0.name).tag(String?.some($0.uid)) }
                } label: {
                    Text("Microphone")
                    Text("Falls back to the default if unplugged")
                }
                .settingAnchor("general.microphone")
                Picker(selection: $settings.ducking) {
                    ForEach(AudioDucker.Mode.allCases, id: \.self) { Text($0.displayName).tag($0) }
                } label: {
                    Text("Other audio while recording")
                    Text("Lowers music and videos so you can hear yourself think")
                }
                .settingAnchor("general.ducking")
                Toggle("Start and stop sounds", isOn: $settings.playSounds)
                    .settingAnchor("general.sounds")
                if settings.playSounds {
                    Picker("Play sounds on", selection: $settings.soundOutputUID) {
                        Text("System default").tag(String?.none)
                        ForEach(outputs) { Text($0.name).tag(String?.some($0.uid)) }
                    }
                    .settingAnchor("general.soundOutput")
                }
            }
        }
        .formStyle(.grouped)
        .onAppear {
            inputs = AudioDevices.inputs()
            outputs = AudioDevices.outputs()
        }
    }
}

/// Shows the current shortcut as a keycap; click Change… and press a new key or combo.
struct ShortcutRecorder: View {
    @Binding var hotkey: Hotkey?
    /// What the reset button restores; nil means "no shortcut".
    var defaultHotkey: Hotkey?
    let controller: DictationController
    @State private var recording = false
    @State private var monitor: Any?

    var body: some View {
        HStack(spacing: 8) {
            Text(recording ? "Press a key…" : (hotkey?.shortName ?? "None"))
                .font(.system(.body, design: .rounded).weight(.medium))
                .padding(.horizontal, 10).padding(.vertical, 3)
                .background(recording ? AnyShapeStyle(.tint.opacity(0.2)) : AnyShapeStyle(.quaternary), in: .rect(cornerRadius: 6))
            Button(recording ? "Cancel" : "Change…") { recording ? stop() : start() }
            if hotkey != defaultHotkey, !recording {
                Button {
                    hotkey = defaultHotkey
                } label: {
                    Image(systemName: defaultHotkey == nil ? "xmark.circle" : "arrow.counterclockwise")
                }
                .buttonStyle(.borderless)
                .help(defaultHotkey == nil ? "Remove shortcut" : "Reset to \(defaultHotkey!.shortName)")
            }
        }
        .onDisappear { stop() }
    }

    private func start() {
        recording = true
        controller.setHotkeyPaused(true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.flagsChanged, .keyDown]) { event in
            MainActor.assumeIsolated { handle(event) }
            return nil
        }
    }

    private func handle(_ event: NSEvent) {
        let code = Int64(event.keyCode)
        switch event.type {
        case .keyDown:
            if code == 53 { stop(); return }  // Esc cancels
            let mods = UInt64(event.modifierFlags.intersection([.command, .option, .control, .shift]).rawValue)
            // NSEvent and CGEvent share the same bit layout for these modifiers.
            guard mods != 0 || (code >= 96 && code <= 122) else { return }  // plain letters need a modifier; F-keys don't
            hotkey = .combo(keyCode: code, modifiers: mods)
            stop()
        case .flagsChanged:
            // A modifier pressed on its own; take it when it's released without another key.
            if let key = KeyNames.modifierKey(for: code) {
                let flags = UInt64(event.modifierFlags.rawValue)
                let isDown = key == .fn
                    ? event.modifierFlags.contains(.function)
                    : flags & ModifierKeyMask.mask(for: key) != 0
                if !isDown {
                    hotkey = .modifier(key)
                    stop()
                }
            }
        default:
            break
        }
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        if recording { controller.setHotkeyPaused(false) }
        recording = false
    }
}

/// Device-specific modifier bits (same values in NSEvent and CGEvent flags).
enum ModifierKeyMask {
    static func mask(for key: ModifierKey) -> UInt64 {
        switch key {
        case .rightOption: 0x40
        case .rightCommand: 0x10
        case .rightControl: 0x2000
        case .fn: 0x80_0000
        }
    }
}
