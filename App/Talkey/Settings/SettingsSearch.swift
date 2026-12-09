import SwiftUI
import TalkeyCore

/// One searchable setting. `id` matches the `.settingAnchor(_:)` on the control in its pane.
struct SettingItem: Identifiable, Hashable {
    let id: String
    let title: String
    let pane: SettingsPane
    var keywords: [String] = []
    /// Shown under the result when the control only appears in some states.
    var note: String?
}

enum SettingsIndex {
    static let items: [SettingItem] = [
        // General
        .init(id: "general.accessibility", title: "Accessibility access", pane: .general, keywords: ["permission", "privacy", "grant", "trust"]),
        .init(id: "general.hotkey", title: "Dictation key", pane: .general, keywords: ["shortcut", "hotkey", "key", "push to talk", "right option", "fn", "globe", "trigger"]),
        .init(id: "general.mode", title: "Behavior", pane: .general, keywords: ["hold", "toggle", "press", "push to talk", "mode", "activation"]),
        .init(id: "general.doubleTap", title: "Double-tap to lock", pane: .general, keywords: ["hands-free", "hands free", "lock", "latch", "double tap"], note: "When Behavior is Hold"),
        .init(id: "general.cancel", title: "Cancel recording", pane: .general, keywords: ["escape", "esc", "stop", "abort", "discard"]),
        .init(id: "general.microphone", title: "Microphone", pane: .general, keywords: ["mic", "input", "device", "airpods", "headset"]),
        .init(id: "general.ducking", title: "Other audio while recording", pane: .general, keywords: ["duck", "lower", "mute", "music", "volume", "pause"]),
        .init(id: "general.sounds", title: "Start and stop sounds", pane: .general, keywords: ["sound", "chime", "beep", "feedback", "audio cue"]),
        .init(id: "general.soundOutput", title: "Play sounds on", pane: .general, keywords: ["output", "speaker", "headphones", "device"], note: "When sounds are on"),

        // Models
        .init(id: "models.parakeet", title: EngineID.parakeetV3.displayName, pane: .models, keywords: ["model", "engine", "download", "default", "european", "nvidia"]),
        .init(id: "models.nemotron", title: EngineID.nemotronStreaming.displayName, pane: .models, keywords: ["model", "engine", "download", "streaming", "live text", "english", "nvidia"]),
        .init(id: "models.qwen3", title: EngineID.qwen3ASR.displayName, pane: .models, keywords: ["model", "engine", "download", "multilingual", "chinese", "languages"]),
        .init(id: "models.omnilingual", title: EngineID.omnilingual.displayName, pane: .models, keywords: ["model", "engine", "download", "indian", "hindi", "tamil", "marathi", "bengali", "telugu", "meta"]),
        .init(id: "models.language", title: "Language", pane: .models, keywords: ["qwen", "detect", "spanish", "french", "german", "chinese", "japanese", "hindi"], note: "When Qwen3-ASR is active"),
        .init(id: "models.omniLanguage", title: "Language", pane: .models, keywords: ["omnilingual", "indian", "script", "hindi", "tamil", "marathi", "bengali", "gujarati", "punjabi", "telugu", "kannada", "malayalam", "urdu", "devanagari"], note: "When Omnilingual ASR is active"),
        .init(id: "models.omniLatin", title: "Keep English words in English letters", pane: .models, keywords: ["omnilingual", "hinglish", "latin", "mixed", "code-switching"], note: "When Omnilingual ASR is active"),
        .init(id: "models.vad", title: "Voice activity detection", pane: .models, keywords: ["vad", "silence", "trim", "hallucination", "noise", "speech"]),
        .init(id: "models.unload", title: "Unload model when idle", pane: .models, keywords: ["memory", "ram", "free", "idle", "timeout"]),

        // Vocabulary
        .init(id: "vocabulary.words", title: "Custom words", pane: .vocabulary, keywords: ["names", "jargon", "spelling", "dictionary", "terms", "correct"]),
        .init(id: "vocabulary.replacements", title: "Replacements", pane: .vocabulary, keywords: ["replace", "substitute", "shortcut", "snippet", "expand", "text"]),
        .init(id: "vocabulary.fillers", title: "Remove filler words", pane: .vocabulary, keywords: ["um", "uh", "filler", "clean"]),
        .init(id: "vocabulary.commands", title: "Spoken commands", pane: .vocabulary, keywords: ["new line", "new paragraph", "scratch that", "undo", "voice commands"]),

        // Post Process
        .init(id: "postProcess.every", title: "Clean up every dictation", pane: .postProcess, keywords: ["apple intelligence", "ai", "cleanup", "rewrite", "polish", "grammar"]),
        .init(id: "postProcess.hotkey", title: "Dictate with cleanup", pane: .postProcess, keywords: ["shortcut", "hotkey", "key", "second key", "ai"]),
        .init(id: "postProcess.prompt", title: "Cleanup prompt", pane: .postProcess, keywords: ["prompt", "instructions", "email", "notes", "format", "template"]),
        .init(id: "postProcess.try", title: "Try a prompt", pane: .postProcess, keywords: ["test", "sample", "preview", "run"]),

        // History
        .init(id: "history.list", title: "Past dictations", pane: .history, keywords: ["transcripts", "star", "copy", "retry", "playback", "search"]),
        .init(id: "history.limit", title: "Keep history", pane: .history, keywords: ["limit", "how many", "retention", "off"]),
        .init(id: "history.recordings", title: "Save recordings", pane: .history, keywords: ["audio", "wav", "recordings", "files", "storage"]),
        .init(id: "history.deleteRecordings", title: "Delete recordings after", pane: .history, keywords: ["retention", "storage", "cleanup", "days"], note: "When recordings are saved"),
        .init(id: "history.clear", title: "Clear history", pane: .history, keywords: ["delete", "erase", "remove", "privacy"]),

        // Advanced
        .init(id: "advanced.login", title: "Open at login", pane: .advanced, keywords: ["startup", "launch", "boot", "login items"]),
        .init(id: "advanced.menuBar", title: "Show menu bar icon", pane: .advanced, keywords: ["menu bar", "icon", "hide", "status bar"]),
        .init(id: "advanced.overlay", title: "Recording overlay", pane: .advanced, keywords: ["hud", "overlay", "indicator", "waveform", "popup"]),
        .init(id: "advanced.overlayPosition", title: "Overlay position", pane: .advanced, keywords: ["top", "bottom", "hud", "where"]),
        .init(id: "advanced.insert", title: "Insert text by", pane: .advanced, keywords: ["paste", "type", "typing", "keystrokes", "output"]),
        .init(id: "advanced.clipboard", title: "Clipboard", pane: .advanced, keywords: ["pasteboard", "restore", "keep", "copy"], note: "When inserting by paste"),
        .init(id: "advanced.autoSubmit", title: "After inserting", pane: .advanced, keywords: ["enter", "return", "send", "submit", "chat"]),
        .init(id: "advanced.space", title: "Add a space after each dictation", pane: .advanced, keywords: ["space", "trailing", "spacing"]),

        // About
        .init(id: "about.version", title: "Version", pane: .about, keywords: ["beta", "build", "update", "release"]),
        .init(id: "about.feedback", title: "Report an issue", pane: .about, keywords: ["bug", "feedback", "github", "help"]),
        .init(id: "about.data", title: "App data folder", pane: .about, keywords: ["finder", "files", "storage", "application support"]),
        .init(id: "about.contact", title: "Contact", pane: .about, keywords: ["email", "support", "help", "feedback"]),
        .init(id: "about.licenses", title: "Open source licenses", pane: .about, keywords: ["acknowledgements", "credits", "third party", "license"]),
    ]

    /// Settings matching every word of the query, best matches first.
    static func search(_ query: String) -> [SettingItem] {
        let words = query.lowercased().split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return [] }
        return items
            .compactMap { item -> (SettingItem, Int)? in
                var total = 0
                for word in words {
                    guard let s = score(word, item) else { return nil }
                    total += s
                }
                return (item, total)
            }
            .sorted { $0.1 > $1.1 }
            .map(\.0)
    }

    private static func score(_ word: String, _ item: SettingItem) -> Int? {
        let title = item.title.lowercased()
        if title.hasPrefix(word) { return 4 }
        if title.split(separator: " ").contains(where: { $0.hasPrefix(word) }) { return 3 }
        if item.keywords.contains(where: { $0.hasPrefix(word) || $0.contains(" \(word)") }) { return 2 }
        if title.contains(word) || item.pane.title.lowercased().hasPrefix(word) { return 1 }
        return nil
    }
}

extension View {
    /// Marks a control as a search target: the search scrolls to it and briefly highlights it.
    func settingAnchor(_ id: String) -> some View {
        modifier(SettingAnchor(id: id))
    }
}

private struct SettingAnchor: ViewModifier {
    let id: String
    @Environment(SettingsNavigation.self) private var navigation

    func body(content: Content) -> some View {
        content
            .id(id)
            .background {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.accentColor.opacity(0.16))
                    .overlay {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(Color.accentColor.opacity(0.5), lineWidth: 1)
                    }
                    .padding(-5)
                    .opacity(navigation.highlight == id ? 1 : 0)
                    .animation(.easeInOut(duration: 0.3), value: navigation.highlight)
            }
    }
}

/// Sidebar results while searching, grouped by pane like System Settings.
struct SettingsSearchResults: View {
    let query: String
    @Environment(SettingsNavigation.self) private var navigation

    var body: some View {
        let results = SettingsIndex.search(query)
        if results.isEmpty {
            ContentUnavailableView.search(text: query)
        } else {
            List {
                ForEach(SettingsPane.allCases.filter { p in results.contains { $0.pane == p } }) { pane in
                    Section {
                        ForEach(results.filter { $0.pane == pane }) { item in
                            Button { navigation.reveal(item) } label: {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(item.title)
                                    if let note = item.note {
                                        Text(note).font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .listRowBackground(
                                navigation.lastRevealed == item.id
                                    ? RoundedRectangle(cornerRadius: 6).fill(Color.accentColor.opacity(0.18)) : nil)
                        }
                    } header: {
                        Label {
                            Text(pane.title)
                        } icon: {
                            PaneIcon(pane: pane, size: 16)
                        }
                    }
                }
            }
        }
    }
}

/// The tinted rounded-square icon used in the sidebar.
struct PaneIcon: View {
    let pane: SettingsPane
    var size: CGFloat = 20

    var body: some View {
        Image(systemName: pane.symbol)
            .font(.system(size: size * 0.55, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(pane.tint.gradient, in: .rect(cornerRadius: size / 4))
    }
}
