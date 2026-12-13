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
            Image(systemName: controller.menuBarSymbol)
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
