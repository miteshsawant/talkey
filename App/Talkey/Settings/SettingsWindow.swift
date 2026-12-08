import AppKit
import SwiftUI
import TalkeyCore

/// Owns the Settings window. A plain NSWindow (rather than a SwiftUI Settings scene) so it can be
/// opened from anywhere, including when the menu bar icon is hidden.
@MainActor
final class SettingsWindowController {
    static let shared = SettingsWindowController()
    private var window: NSWindow?
    var controller: DictationController?
    var models: ModelManager?

    func show(_ pane: SettingsPane? = nil) {
        guard let controller, let models else { return }
        if let pane { SettingsNavigation.shared.selection = pane }
        if window == nil {
            let host = NSHostingController(
                rootView: SettingsRootView(controller: controller, models: models)
                    .environment(SettingsNavigation.shared))
            host.sceneBridgingOptions = [.toolbars, .title]
            let window = NSWindow(contentViewController: host)
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.toolbarStyle = .unified
            window.title = "Talkey Settings"
            window.setContentSize(NSSize(width: 780, height: 580))
            window.contentMinSize = NSSize(width: 680, height: 460)
            window.isReleasedWhenClosed = false
            window.setFrameAutosaveName("TalkeySettings")
            window.center()
            self.window = window
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

enum SettingsPane: String, CaseIterable, Identifiable {
    case general, models, vocabulary, postProcess, history, advanced, about
    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: "General"
        case .models: "Models"
        case .vocabulary: "Vocabulary"
        case .postProcess: "Post Process"
        case .history: "History"
        case .advanced: "Advanced"
        case .about: "About"
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape.fill"
        case .models: "waveform"
        case .vocabulary: "character.book.closed.fill"
        case .postProcess: "sparkles"
        case .history: "clock.fill"
        case .advanced: "slider.horizontal.3"
        case .about: "info"
        }
    }

    var tint: Color {
        switch self {
        case .general: .gray
        case .models: .blue
        case .vocabulary: .orange
        case .postProcess: .purple
        case .history: .green
        case .advanced: .indigo
        case .about: .secondary
        }
    }

    /// Words the sidebar search matches, beyond the title.
    var keywords: [String] {
        switch self {
        case .general: ["shortcut", "hotkey", "key", "hold", "toggle", "microphone", "mic", "sound", "audio", "lower", "mute", "double"]
        case .models: ["parakeet", "nemotron", "qwen", "download", "language", "engine", "delete", "unload", "memory"]
        case .vocabulary: ["custom", "words", "replace", "filler", "scratch", "new line", "spelling", "names"]
        case .postProcess: ["apple intelligence", "ai", "cleanup", "prompt", "rewrite", "email", "polish", "format"]
        case .history: ["recordings", "star", "retry", "playback", "delete", "limit", "transcripts"]
        case .advanced: ["login", "startup", "menu bar", "icon", "overlay", "hud", "paste", "clipboard", "submit", "enter", "space"]
        case .about: ["version", "github", "folder", "data"]
        }
    }
}

@MainActor
@Observable
final class SettingsNavigation {
    static let shared = SettingsNavigation()
    var selection: SettingsPane? = .general
}

struct SettingsRootView: View {
    let controller: DictationController
    let models: ModelManager
    @Environment(SettingsNavigation.self) private var navigation
    @State private var search = ""

    private var panes: [SettingsPane] {
        let q = search.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return SettingsPane.allCases }
        return SettingsPane.allCases.filter { pane in
            pane.title.lowercased().contains(q) || pane.keywords.contains { $0.contains(q) }
        }
    }

    var body: some View {
        @Bindable var navigation = navigation
        NavigationSplitView {
            List(panes, selection: $navigation.selection) { pane in
                Label {
                    Text(pane.title)
                } icon: {
                    Image(systemName: pane.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 20, height: 20)
                        .background(pane.tint.gradient, in: .rect(cornerRadius: 5))
                }
                .tag(pane)
            }
            .searchable(text: $search, placement: .sidebar, prompt: "Search")
            .navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 260)
        } detail: {
            Group {
                switch navigation.selection ?? .general {
                case .general: GeneralPane(controller: controller)
                case .models: ModelsPane(models: models)
                case .vocabulary: VocabularyPane()
                case .postProcess: PostProcessPane(controller: controller)
                case .history: HistoryPane(controller: controller)
                case .advanced: AdvancedPane()
                case .about: AboutPane()
                }
            }
            .navigationTitle((navigation.selection ?? .general).title)
        }
    }
}

/// A settings row with a title, an optional explanation underneath, and a control on the right.
struct SettingRow<Control: View>: View {
    let title: String
    var detail: String?
    @ViewBuilder var control: Control

    var body: some View {
        LabeledContent {
            control
        } label: {
            Text(title)
            if let detail { Text(detail) }
        }
    }
}
