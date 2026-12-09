import Foundation
import Observation
import ServiceManagement
import TalkeyCore

/// Every user preference, persisted in UserDefaults. The single source of truth for settings.
@MainActor
@Observable
final class SettingsStore {
    static let shared = SettingsStore()
    @ObservationIgnored private let defaults = UserDefaults.standard

    enum OverlayStyle: String, CaseIterable, Codable {
        case live, minimal, off
        var displayName: String {
            switch self {
            case .live: "Show live text"
            case .minimal: "Waveform only"
            case .off: "Hidden"
            }
        }
    }

    enum OverlayPosition: String, CaseIterable, Codable {
        case bottom, top
        var displayName: String { self == .bottom ? "Bottom" : "Top" }
    }

    enum UnloadAfter: Int, CaseIterable, Codable {
        case never = 0, fiveMinutes = 300, fifteenMinutes = 900, oneHour = 3600, fourHours = 14400
        var displayName: String {
            switch self {
            case .never: "Never"
            case .fiveMinutes: "After 5 minutes"
            case .fifteenMinutes: "After 15 minutes"
            case .oneHour: "After 1 hour"
            case .fourHours: "After 4 hours"
            }
        }
    }

    enum RecordingRetention: Int, CaseIterable, Codable {
        case never = 0, oneDay = 86_400, oneWeek = 604_800, twoWeeks = 1_209_600, oneMonth = 2_592_000
        var displayName: String {
            switch self {
            case .never: "Never"
            case .oneDay: "After 1 day"
            case .oneWeek: "After 1 week"
            case .twoWeeks: "After 2 weeks"
            case .oneMonth: "After 1 month"
            }
        }
        var seconds: TimeInterval? { self == .never ? nil : TimeInterval(rawValue) }
    }

    // Post process (Apple Intelligence)
    var cleanupEveryDictation: Bool { didSet { save(cleanupEveryDictation, "cleanupEveryDictation") } }
    /// A second key that dictates with cleanup, whatever the setting above.
    var cleanupHotkey: Hotkey? { didSet { save(cleanupHotkey?.storageKey, "cleanupHotkey") } }
    var cleanupPrompts: [CleanupPrompt] {
        didSet { defaults.set(try? JSONEncoder().encode(cleanupPrompts), forKey: "cleanupPrompts") }
    }
    var selectedPromptID: UUID? { didSet { save(selectedPromptID?.uuidString, "selectedPromptID") } }

    var selectedPrompt: CleanupPrompt {
        cleanupPrompts.first { $0.id == selectedPromptID } ?? cleanupPrompts.first ?? CleanupPrompt.defaults[0]
    }

    // History
    /// Most recent unstarred dictations to keep. 0 turns history off.
    var historyLimit: Int { didSet { save(historyLimit, "historyLimit") } }
    var saveRecordings: Bool { didSet { save(saveRecordings, "saveRecordings") } }
    var deleteRecordingsAfter: RecordingRetention { didSet { save(deleteRecordingsAfter.rawValue, "deleteRecordingsAfter") } }

    // Transcription
    /// Trim silence with Silero VAD and skip recordings with no speech.
    var voiceActivityDetection: Bool { didSet { save(voiceActivityDetection, "voiceActivityDetection") } }

    // General
    var hotkey: Hotkey { didSet { defaults.set(hotkey.storageKey, forKey: "hotkey") } }
    var mode: ActivationMode { didSet { save(mode.rawValue, "mode") } }
    var doubleTapToLock: Bool { didSet { save(doubleTapToLock, "doubleTapToLock") } }
    var microphoneUID: String? { didSet { save(microphoneUID, "microphoneUID") } }
    var ducking: AudioDucker.Mode { didSet { save(ducking.rawValue, "ducking") } }
    var playSounds: Bool { didSet { save(playSounds, "playSounds") } }
    var soundOutputUID: String? { didSet { save(soundOutputUID, "soundOutputUID") } }

    // Models
    var engine: EngineID { didSet { save(engine.rawValue, "engine") } }
    /// Qwen3-ASR language hint; nil auto-detects.
    var qwenLanguage: String? { didSet { save(qwenLanguage, "qwenLanguage") } }
    /// Omnilingual's script mask; nil turns it off.
    var omniLanguage: IndicLanguage? { didSet { save(omniLanguage?.rawValue ?? "none", "omniLanguage") } }
    /// Lets Omnilingual keep English words in Latin letters.
    var omniAllowLatin: Bool { didSet { save(omniAllowLatin, "omniAllowLatin") } }
    var unloadAfter: UnloadAfter { didSet { save(unloadAfter.rawValue, "unloadAfter") } }

    // Vocabulary
    var customWords: [String] { didSet { save(customWords, "customWords") } }
    var replacements: [TextPostProcessor.Replacement] {
        didSet { defaults.set(try? JSONEncoder().encode(replacements), forKey: "replacements") }
    }
    var removeFillers: Bool { didSet { save(removeFillers, "removeFillers") } }
    var spokenCommands: Bool { didSet { save(spokenCommands, "spokenCommands") } }

    // Output
    var pasteMethod: TextInserter.Method { didSet { save(pasteMethod.rawValue, "pasteMethod") } }
    var clipboard: TextInserter.ClipboardHandling { didSet { save(clipboard.rawValue, "clipboard") } }
    var autoSubmit: TextInserter.AutoSubmit { didSet { save(autoSubmit.rawValue, "autoSubmit") } }
    var trailingSpace: Bool { didSet { save(trailingSpace, "trailingSpace") } }

    // App
    var showMenuBarIcon: Bool { didSet { save(showMenuBarIcon, "showMenuBarIcon") } }
    var overlayStyle: OverlayStyle { didSet { save(overlayStyle.rawValue, "overlayStyle") } }
    var overlayPosition: OverlayPosition { didSet { save(overlayPosition.rawValue, "overlayPosition") } }

    /// Backed by the system, not UserDefaults.
    var launchAtLogin: Bool {
        get {
            access(keyPath: \.launchAtLogin)
            return SMAppService.mainApp.status == .enabled
        }
        set {
            withMutation(keyPath: \.launchAtLogin) {
                do {
                    if newValue { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                } catch {
                    NSLog("Talkey: launch at login change failed: \(error)")
                }
            }
        }
    }

    var postProcessor: TextPostProcessor {
        TextPostProcessor(
            removeFillers: removeFillers, customWords: customWords, replacements: replacements,
            spokenCommands: spokenCommands)
    }

    private init() {
        let d = UserDefaults.standard
        func value<T: RawRepresentable>(_ key: String, _ fallback: T) -> T where T.RawValue == String {
            d.string(forKey: key).flatMap { T(rawValue: $0) } ?? fallback
        }
        func bool(_ key: String, _ fallback: Bool) -> Bool { d.object(forKey: key) as? Bool ?? fallback }

        hotkey = d.string(forKey: "hotkey").flatMap(Hotkey.init(storageKey:)) ?? .default
        mode = value("mode", .hold)
        doubleTapToLock = bool("doubleTapToLock", true)
        microphoneUID = d.string(forKey: "microphoneUID")
        ducking = value("ducking", .lower)
        playSounds = bool("playSounds", true)
        soundOutputUID = d.string(forKey: "soundOutputUID")

        engine = value("engine", .parakeetV3)
        qwenLanguage = d.string(forKey: "qwenLanguage")
        omniLanguage = d.string(forKey: "omniLanguage").map { IndicLanguage(rawValue: $0) } ?? .hindi
        omniAllowLatin = bool("omniAllowLatin", false)
        unloadAfter = UnloadAfter(rawValue: d.integer(forKey: "unloadAfter")) ?? .never

        // Seed the app's own name so it is spelled right out of the box.
        customWords = d.stringArray(forKey: "customWords") ?? ["Talkey"]
        replacements =
            d.data(forKey: "replacements").flatMap {
                try? JSONDecoder().decode([TextPostProcessor.Replacement].self, from: $0)
            } ?? []
        removeFillers = bool("removeFillers", true)
        spokenCommands = bool("spokenCommands", true)

        pasteMethod = value("pasteMethod", .paste)
        clipboard = value("clipboard", .restore)
        autoSubmit = value("autoSubmit", .off)
        trailingSpace = bool("trailingSpace", true)

        cleanupEveryDictation = bool("cleanupEveryDictation", false)
        cleanupHotkey = d.string(forKey: "cleanupHotkey").flatMap { Hotkey(storageKey: $0) }
        cleanupPrompts =
            d.data(forKey: "cleanupPrompts").flatMap { try? JSONDecoder().decode([CleanupPrompt].self, from: $0) }
            ?? CleanupPrompt.defaults
        selectedPromptID = d.string(forKey: "selectedPromptID").flatMap { UUID(uuidString: $0) }

        historyLimit = d.object(forKey: "historyLimit") as? Int ?? 100
        saveRecordings = bool("saveRecordings", true)
        deleteRecordingsAfter = RecordingRetention(rawValue: d.object(forKey: "deleteRecordingsAfter") as? Int ?? 1_209_600) ?? .twoWeeks
        voiceActivityDetection = bool("voiceActivityDetection", true)

        showMenuBarIcon = bool("showMenuBarIcon", true)
        overlayStyle = value("overlayStyle", .live)
        overlayPosition = value("overlayPosition", .bottom)
    }

    private func save(_ value: Any?, _ key: String) {
        if let value { defaults.set(value, forKey: key) } else { defaults.removeObject(forKey: key) }
    }
}
