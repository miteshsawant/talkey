import SwiftUI
import TalkeyCore

@main
struct TalkeyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var controller: DictationController
    @State private var models: ModelManager
    private let hud: RecordingHUDController

    init() {
        let history = HistoryStore()
        let controller = DictationController(history: history)
        let models = ModelManager()
        _controller = State(initialValue: controller)
        _models = State(initialValue: models)
        hud = RecordingHUDController(controller: controller)
        SettingsWindowController.shared.controller = controller
        SettingsWindowController.shared.models = models
        controller.start()
    }

    var body: some Scene {
        MenuBarExtra(isInserted: Binding(
            get: { SettingsStore.shared.showMenuBarIcon },
            set: { SettingsStore.shared.showMenuBarIcon = $0 }
        )) {
            MenuContent(controller: controller)
        } label: {
            Image(systemName: controller.state.symbol)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Opening Talkey again (Finder, Spotlight, Dock) shows Settings, the way back in
    /// when the menu bar icon is hidden.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        MainActor.assumeIsolated { SettingsWindowController.shared.show() }
        return true
    }
}

struct MenuContent: View {
    let controller: DictationController
    @Bindable private var settings = SettingsStore.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(controller.state.label, systemImage: controller.state.symbol)
                    .font(.headline)
                Spacer()
                if AppVersion.isBeta { BetaBadge() }
            }

            if !controller.hasAccessibility || !controller.hotkeyActive {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Talkey needs Accessibility access to notice the dictation key in any app and paste your words. Nothing else uses it.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack {
                        Button("Grant Access…") { controller.requestAccessibility() }
                            .buttonStyle(.borderedProminent)
                        Button("Open Settings") { controller.openAccessibilitySettings() }
                            .buttonStyle(.link)
                    }
                }
            } else if controller.state == .ready {
                Text(settings.mode == .hold
                    ? "Hold \(settings.hotkey.shortName) and talk."
                    : "Press \(settings.hotkey.shortName) to start and stop.")
                    .foregroundStyle(.secondary)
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

            Picker("Model", selection: $settings.engine) {
                ForEach(EngineID.allCases, id: \.self) { Text($0.displayName).tag($0) }
            }

            Divider()
            HStack {
                Button("Settings…") { SettingsWindowController.shared.show() }
                    .keyboardShortcut(",")
                Spacer()
                Button("Quit Talkey") { NSApplication.shared.terminate(nil) }
                    .keyboardShortcut("q")
            }
        }
        .padding()
        .frame(width: 300)
    }
}
