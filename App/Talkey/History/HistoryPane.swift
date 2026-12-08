import AVFoundation
import SwiftUI
import TalkeyCore

struct HistoryPane: View {
    let controller: DictationController
    private var history: HistoryStore { controller.history }
    @Bindable private var settings = SettingsStore.shared
    @State private var search = ""
    @State private var starredOnly = false
    @State private var player = ClipPlayer()
    @State private var retrying: UUID?
    @State private var confirmClear = false

    var body: some View {
        let entries = history.entries(starredOnly: starredOnly, search: search)
        Form {
            Section {
                if entries.isEmpty {
                    ContentUnavailableView(
                        starredOnly ? "No starred dictations" : (search.isEmpty ? "Nothing yet" : "No matches"),
                        systemImage: starredOnly ? "star" : "clock",
                        description: Text(search.isEmpty ? "Your dictations show up here." : "Try another search."))
                } else {
                    ForEach(entries) { entry in
                        HistoryRow(
                            entry: entry,
                            hasAudio: history.audioURL(for: entry) != nil,
                            player: player,
                            isRetrying: retrying == entry.id,
                            play: { if let url = history.audioURL(for: entry) { player.toggle(url, id: entry.id) } },
                            copy: {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(entry.text, forType: .string)
                            },
                            star: { history.toggleStar(entry) },
                            retry: {
                                retrying = entry.id
                                Task {
                                    try? await controller.retry(entry)
                                    retrying = nil
                                }
                            },
                            delete: {
                                if player.playingID == entry.id { player.stop() }
                                history.delete(entry)
                            })
                    }
                }
            } header: {
                HStack {
                    Picker("", selection: $starredOnly) {
                        Text("All").tag(false)
                        Text("Starred").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                    TextField("Search", text: $search)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 220)
                    Spacer()
                    Button {
                        NSWorkspace.shared.open(HistoryStore.recordingsFolder)
                    } label: {
                        Label("Recordings", systemImage: "folder")
                    }
                    .buttonStyle(.borderless)
                    .help("Open the recordings folder")
                }
                .settingAnchor("history.list")
            }

            Section("Keep") {
                Picker(selection: $settings.historyLimit) {
                    ForEach([0, 25, 50, 100, 250, 500, 1000], id: \.self) { n in
                        Text(n == 0 ? "Off" : "Last \(n)").tag(n)
                    }
                } label: {
                    Text("History")
                    Text("Starred dictations are always kept")
                }
                .settingAnchor("history.limit")
                Toggle("Save recordings", isOn: $settings.saveRecordings)
                    .settingAnchor("history.recordings")
                if settings.saveRecordings {
                    Picker("Delete recordings", selection: $settings.deleteRecordingsAfter) {
                        ForEach(SettingsStore.RecordingRetention.allCases, id: \.self) { Text($0.displayName).tag($0) }
                    }
                    .settingAnchor("history.deleteRecordings")
                }
                Button("Clear History…", role: .destructive) { confirmClear = true }
                    .settingAnchor("history.clear")
            }
        }
        .formStyle(.grouped)
        .onChange(of: settings.historyLimit) { history.prune() }
        .onChange(of: settings.deleteRecordingsAfter) { history.prune() }
        .onDisappear { player.stop() }
        .confirmationDialog("Clear history?", isPresented: $confirmClear) {
            Button("Clear All but Starred", role: .destructive) { history.deleteAll(keepStarred: true) }
            Button("Clear Everything", role: .destructive) { history.deleteAll(keepStarred: false) }
        } message: {
            Text("Recordings are deleted too. This can't be undone.")
        }
    }
}

private struct HistoryRow: View {
    let entry: HistoryEntry
    let hasAudio: Bool
    let player: ClipPlayer
    let isRetrying: Bool
    let play: () -> Void
    let copy: () -> Void
    let star: () -> Void
    let retry: () -> Void
    let delete: () -> Void

    private var isPlaying: Bool { player.playingID == entry.id }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text(entry.date, format: .dateTime.month(.abbreviated).day().hour().minute())
                    .font(.caption).foregroundStyle(.secondary)
                Text("·").foregroundStyle(.tertiary)
                Text(EngineID(rawValue: entry.engine)?.shortName ?? entry.engine)
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                HStack(spacing: 2) {
                    iconButton("doc.on.doc", help: "Copy", action: copy)
                    iconButton(entry.starred ? "star.fill" : "star", help: entry.starred ? "Unstar" : "Star", action: star)
                        .foregroundStyle(entry.starred ? AnyShapeStyle(.yellow) : AnyShapeStyle(.secondary))
                    if hasAudio {
                        if isRetrying {
                            ProgressView().controlSize(.small).frame(width: 26)
                        } else {
                            iconButton("arrow.clockwise", help: "Transcribe again with the current model", action: retry)
                        }
                    }
                    iconButton("trash", help: "Delete", action: delete)
                }
            }
            Text(entry.text)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            if hasAudio {
                HStack(spacing: 8) {
                    Button(action: play) {
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            .frame(width: 16)
                    }
                    .buttonStyle(.borderless)
                    ProgressView(value: isPlaying ? player.progress : 0)
                        .progressViewStyle(.linear)
                    Text(Duration.seconds(entry.duration.rounded()), format: .time(pattern: .minuteSecond))
                        .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func iconButton(_ symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).frame(width: 22, height: 22)
        }
        .buttonStyle(.borderless)
        .help(help)
    }
}

/// Plays one recording at a time and reports progress.
@MainActor
@Observable
final class ClipPlayer {
    private(set) var playingID: UUID?
    private(set) var progress: Double = 0
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var ticker: Task<Void, Never>?

    func toggle(_ url: URL, id: UUID) {
        if playingID == id {
            stop()
            return
        }
        stop()
        guard let player = try? AVAudioPlayer(contentsOf: url) else { return }
        self.player = player
        playingID = id
        player.play()
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                guard let self, let player = self.player else { return }
                self.progress = player.duration > 0 ? player.currentTime / player.duration : 0
                if !player.isPlaying {
                    self.stop()
                    return
                }
            }
        }
    }

    func stop() {
        ticker?.cancel()
        ticker = nil
        player?.stop()
        player = nil
        playingID = nil
        progress = 0
    }
}
