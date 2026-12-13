import Foundation
import Observation
import SwiftData
import TalkeyCore

/// One dictation: what was said, what was inserted, and optionally the audio.
@Model
final class HistoryEntry {
    @Attribute(.unique) var id: UUID
    var date: Date
    /// The text that was inserted (after cleanup).
    var text: String
    /// What the model heard, before cleanup.
    var rawText: String
    var engine: String
    var duration: TimeInterval
    var starred: Bool
    /// File name inside the recordings folder, if the audio was kept.
    var audioFile: String?

    init(text: String, rawText: String, engine: EngineID, duration: TimeInterval, audioFile: String?) {
        id = UUID()
        date = .now
        self.text = text
        self.rawText = rawText
        self.engine = engine.rawValue
        self.duration = duration
        starred = false
        self.audioFile = audioFile
    }
}

/// Saves dictations and their recordings, and enforces the history limit and audio retention.
@MainActor
@Observable
final class HistoryStore {
    let container: ModelContainer
    var context: ModelContext { container.mainContext }
    /// Bumped on every change so views refetch.
    private(set) var revision = 0

    static var folder: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Talkey", isDirectory: true)
    }
    static var recordingsFolder: URL { folder.appendingPathComponent("Recordings", isDirectory: true) }

    init() {
        try? FileManager.default.createDirectory(at: Self.recordingsFolder, withIntermediateDirectories: true)
        let config = ModelConfiguration(url: Self.folder.appendingPathComponent("History.store"))
        do {
            container = try ModelContainer(for: HistoryEntry.self, configurations: config)
        } catch {
            // A broken store shouldn't stop dictation; fall back to memory for this session.
            NSLog("Talkey: history store failed to open: \(error)")
            container = try! ModelContainer(
                for: HistoryEntry.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        }
        prune()
    }

    func entries(starredOnly: Bool = false, search: String = "") -> [HistoryEntry] {
        _ = revision
        var descriptor = FetchDescriptor<HistoryEntry>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        let q = search.trimmingCharacters(in: .whitespaces)
        switch (starredOnly, q.isEmpty) {
        case (true, true): descriptor.predicate = #Predicate { $0.starred }
        case (true, false): descriptor.predicate = #Predicate { $0.starred && $0.text.localizedStandardContains(q) }
        case (false, false): descriptor.predicate = #Predicate { $0.text.localizedStandardContains(q) }
        case (false, true): break
        }
        return (try? context.fetch(descriptor)) ?? []
    }

    /// The newest entries, for the menu bar popup.
    func recent(_ limit: Int) -> [HistoryEntry] {
        _ = revision
        var descriptor = FetchDescriptor<HistoryEntry>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        descriptor.fetchLimit = limit
        return (try? context.fetch(descriptor)) ?? []
    }

    var latest: HistoryEntry? {
        _ = revision
        var descriptor = FetchDescriptor<HistoryEntry>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    @discardableResult
    func add(text: String, rawText: String, engine: EngineID, samples: [Float]) -> HistoryEntry? {
        let settings = SettingsStore.shared
        guard settings.historyLimit > 0 else { return nil }
        var fileName: String?
        if settings.saveRecordings, !samples.isEmpty {
            let name = "\(UUID().uuidString).wav"
            if (try? PCM.writeWAV(samples, to: Self.recordingsFolder.appendingPathComponent(name))) != nil {
                fileName = name
            }
        }
        let entry = HistoryEntry(
            text: text, rawText: rawText, engine: engine,
            duration: Double(samples.count) / talkeySampleRate, audioFile: fileName)
        context.insert(entry)
        save()
        prune()
        return entry
    }

    func audioURL(for entry: HistoryEntry) -> URL? {
        guard let name = entry.audioFile else { return nil }
        let url = Self.recordingsFolder.appendingPathComponent(name)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    func toggleStar(_ entry: HistoryEntry) {
        entry.starred.toggle()
        save()
    }

    func update(_ entry: HistoryEntry, text: String, rawText: String, engine: EngineID) {
        entry.text = text
        entry.rawText = rawText
        entry.engine = engine.rawValue
        save()
    }

    func delete(_ entry: HistoryEntry) {
        removeAudio(entry)
        context.delete(entry)
        save()
    }

    func deleteAll(keepStarred: Bool) {
        for entry in entries() where !(keepStarred && entry.starred) {
            removeAudio(entry)
            context.delete(entry)
        }
        save()
    }

    /// Drops the oldest unstarred entries over the limit, and audio older than the retention period.
    func prune() {
        let settings = SettingsStore.shared
        let all = entries()
        let unstarred = all.filter { !$0.starred }
        if unstarred.count > settings.historyLimit {
            for entry in unstarred.dropFirst(settings.historyLimit) {
                removeAudio(entry)
                context.delete(entry)
            }
        }
        if let maxAge = settings.deleteRecordingsAfter.seconds {
            let cutoff = Date().addingTimeInterval(-maxAge)
            for entry in all where entry.date < cutoff && !entry.starred && entry.audioFile != nil {
                removeAudio(entry)
                entry.audioFile = nil
            }
        }
        save()
    }

    private func removeAudio(_ entry: HistoryEntry) {
        if let url = audioURL(for: entry) { try? FileManager.default.removeItem(at: url) }
    }

    private func save() {
        try? context.save()
        revision += 1
    }
}
