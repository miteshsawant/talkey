import SwiftUI
import TalkeyCore

@main
struct TalkeyApp: App {
    @State private var controller = DictationController()

    var body: some Scene {
        MenuBarExtra {
            MenuContent(controller: controller)
        } label: {
            Image(systemName: controller.state.symbol)
                .task { controller.start() }
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(controller: controller)
        }
    }
}

struct MenuContent: View {
    @Bindable var controller: DictationController
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(controller.state.label, systemImage: controller.state.symbol)
                .font(.headline)

            if !controller.hasAccessibility || !controller.hotkeyActive {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Talkey needs Accessibility access to notice the dictation key in any app and paste your words. Nothing else uses it.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    HStack {
                        Button("Grant Access…") { controller.requestAccessibility() }
                            .buttonStyle(.borderedProminent)
                        Button("Open Settings") { controller.openAccessibilitySettings() }
                            .buttonStyle(.link)
                    }
                }
            } else if controller.state == .ready {
                Text(controller.mode == .hold
                    ? "Hold \(controller.hotkey.displayName) and talk."
                    : "Press \(controller.hotkey.displayName) to start and stop.")
                    .foregroundStyle(.secondary)
            }

            if controller.state == .recording, !controller.partialText.isEmpty {
                Text(controller.partialText)
                    .font(.callout)
                    .lineLimit(4)
            }

            if !controller.lastTranscript.isEmpty {
                GroupBox {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(controller.lastTranscript)
                            .lineLimit(4)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button("Copy") { controller.copyLastTranscript() }
                            .controlSize(.small)
                    }
                }
            }

            Picker("Model", selection: $controller.engineID) {
                ForEach(EngineID.allCases, id: \.self) { Text($0.displayName).tag($0) }
            }

            Divider()
            HStack {
                Button("Settings…") { openSettings() }
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
            }
        }
        .padding()
        .frame(width: 300)
    }
}

struct SettingsView: View {
    @Bindable var controller: DictationController

    var body: some View {
        TabView {
            Tab("General", systemImage: "gearshape") {
                Form {
                    Toggle("Play start and stop sounds", isOn: $controller.playSounds)
                    LabeledContent("Accessibility") {
                        if controller.hasAccessibility {
                            Text("Granted").foregroundStyle(.secondary)
                        } else {
                            Button("Grant…") { controller.requestAccessibility() }
                        }
                    }
                }
                .formStyle(.grouped)
            }
            Tab("Engine", systemImage: "waveform") {
                Form {
                    Picker("Model", selection: $controller.engineID) {
                        ForEach(EngineID.allCases, id: \.self) { Text($0.displayName).tag($0) }
                    }
                    Text("Models download on first use and run entirely on this Mac.")
                        .foregroundStyle(.secondary)
                }
                .formStyle(.grouped)
            }
            Tab("Shortcuts", systemImage: "keyboard") {
                Form {
                    Picker("Dictation key", selection: $controller.hotkey) {
                        ForEach(Hotkey.presets, id: \.self) { Text($0.displayName).tag($0) }
                    }
                    Picker("Mode", selection: $controller.mode) {
                        ForEach(ActivationMode.allCases, id: \.self) { Text($0.displayName).tag($0) }
                    }
                    if controller.hotkey == .modifier(.fn) {
                        Text("Turn off the Fn shortcut for macOS Dictation in System Settings > Keyboard, or both will start.")
                            .foregroundStyle(.secondary)
                    }
                }
                .formStyle(.grouped)
            }
            Tab("History", systemImage: "clock") {
                Form { Text("Coming in milestone 5.") }.formStyle(.grouped)
            }
        }
        .frame(width: 480, height: 320)
    }
}
