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
}

@MainActor
@Observable
final class SettingsNavigation {
    static let shared = SettingsNavigation()
    var selection: SettingsPane? = .general
    /// The setting currently flashing after a search jump.
    var highlight: String?
    /// The last search result opened, kept selected in the results list.
    var lastRevealed: String?
    private var clearTask: Task<Void, Never>?

    /// Opens the setting's pane, scrolls to it, and highlights it for a moment.
    func reveal(_ item: SettingItem) {
        selection = item.pane
        lastRevealed = item.id
        highlight = nil
        clearTask?.cancel()
        clearTask = Task { [weak self] in
            // Let the pane appear before scrolling, then hold the highlight briefly.
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled else { return }
            self?.highlight = item.id
            try? await Task.sleep(for: .seconds(1.8))
            guard !Task.isCancelled else { return }
            self?.highlight = nil
        }
    }
}

struct SettingsRootView: View {
    let controller: DictationController
    let models: ModelManager
    @Environment(SettingsNavigation.self) private var navigation
    @State private var search = ""

    private var query: String { search.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        @Bindable var navigation = navigation
        NavigationSplitView {
            Group {
                if query.isEmpty {
                    List(SettingsPane.allCases, selection: $navigation.selection) { pane in
                        Label {
                            Text(pane.title)
                        } icon: {
                            PaneIcon(pane: pane)
                        }
                        .tag(pane)
                    }
                } else {
                    SettingsSearchResults(query: query)
                }
            }
            .searchable(text: $search, placement: .sidebar, prompt: "Search Settings")
            .onSubmit(of: .search) {
                if let first = SettingsIndex.search(query).first { navigation.reveal(first) }
            }
            .onChange(of: search) { if query.isEmpty { navigation.lastRevealed = nil } }
            .navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 260)
        } detail: {
            ScrollViewReader { proxy in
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
            .onChange(of: navigation.highlight) { _, id in
                guard let id else { return }
                withAnimation(.easeInOut(duration: 0.25)) { proxy.scrollTo(id, anchor: .center) }
            }
            }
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
