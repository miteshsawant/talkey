import SwiftUI
import TalkeyCore

@main
struct TalkeyApp: App {
    @AppStorage("engine") private var engine: EngineID = .parakeetV3

    var body: some Scene {
        MenuBarExtra("Talkey", systemImage: "waveform") {
            MenuContent(engine: $engine)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(engine: $engine)
        }
    }
}

/// Placeholder menu. The real dictation loop arrives in milestone 2.
struct MenuContent: View {
    @Binding var engine: EngineID
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Ready", systemImage: "mic")
                .font(.headline)
            Text("Hold the dictation key to talk.")
                .foregroundStyle(.secondary)

            Picker("Model", selection: $engine) {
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
        .frame(width: 280)
    }
}

struct SettingsView: View {
    @Binding var engine: EngineID

    var body: some View {
        TabView {
            Tab("General", systemImage: "gearshape") { Form { Text("Coming in milestone 4.") }.formStyle(.grouped) }
            Tab("Engine", systemImage: "waveform") {
                Form {
                    Picker("Model", selection: $engine) {
                        ForEach(EngineID.allCases, id: \.self) { Text($0.displayName).tag($0) }
                    }
                }
                .formStyle(.grouped)
            }
            Tab("Shortcuts", systemImage: "keyboard") { Form { Text("Coming in milestone 2.") }.formStyle(.grouped) }
            Tab("History", systemImage: "clock") { Form { Text("Coming in milestone 5.") }.formStyle(.grouped) }
        }
        .frame(width: 480, height: 320)
    }
}
