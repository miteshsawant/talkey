import AppKit
import Observation
import TalkeyCore

/// Runs the dictation loop: hotkey down → record → hotkey up → transcribe → clean up → insert.
@MainActor
@Observable
final class DictationController {
    enum State: Equatable {
        case loadingModel(Double)
        /// Ready to record. The model may be unloaded to save memory; it reloads on the next use.
        case ready
        case recording
        case transcribing
        case error(String)

        var label: String {
            switch self {
            case .loadingModel(let p): p > 0 && p < 1 ? "Downloading model… \(Int(p * 100))%" : "Loading model…"
            case .ready: "Ready"
            case .recording: "Listening…"
            case .transcribing: "Transcribing…"
            case .error(let message): message
            }
        }

        var symbol: String {
            switch self {
            case .loadingModel: "arrow.down.circle"
            case .ready: "waveform"
            case .recording: "mic.fill"
            case .transcribing: "ellipsis"
            case .error: "exclamationmark.triangle"
            }
        }
    }

    /// What the floating recording HUD shows.
    enum HUDPhase: Equatable {
        case hidden
        case listening
        case transcribing
        /// Apple Intelligence is rewriting the transcript.
        case polishing
        case done
        case error(String)
    }

    let settings = SettingsStore.shared
    let history: HistoryStore
    private let vad = VoiceActivity()

    private(set) var state: State = .loadingModel(0)
    private(set) var hudPhase: HUDPhase = .hidden
    private(set) var lastTranscript = ""
    /// Live text from a streaming engine while recording.
    private(set) var partialText = ""
    /// Recent input levels (0...1), newest last, for the HUD waveform.
    private(set) var levels: [Float] = Array(repeating: 0, count: DictationController.levelCount)
    private(set) var recordingStarted: Date?
    /// Hands-free: recording continues after the key is released (double-tap to lock).
    private(set) var isLocked = false
    static let levelCount = 14

    private(set) var hasAccessibility = TextInserter.hasAccessibility
    private(set) var hotkeyActive = false
    /// Turned on from the menu bar popup: the dictation key does nothing until it's turned off.
    private(set) var isPaused = false
    /// Changes to an `EngineID` while a model downloads from the Models page.
    private(set) var isEngineLoaded = false

    private var engine: (any TranscriptionEngine)?
    private var loadTask: Task<(any TranscriptionEngine)?, Never>?
    private var recorder: MicrophoneRecorder?
    private var feeder: Task<Void, Error>?
    /// The streaming engine fed during the current recording, if any.
    private var streamingEngine: (any StreamingTranscriptionEngine)?
    private var monitor: HotkeyMonitor?
    /// Watches the optional "dictate with cleanup" key.
    private var cleanupMonitor: HotkeyMonitor?
    /// Whether the current recording gets an Apple Intelligence pass.
    private var cleanupThisRecording = false
    private var permissionPoll: Task<Void, Never>?
    private var unloadTimer: Task<Void, Never>?
    private let ducker = AudioDucker()
    /// Characters inserted last time, so "scratch that" can remove them.
    private var lastInsertedLength = 0
    private var lastTapRelease: Date?
    private var pressStarted: Date?

    /// Clips shorter than this are treated as accidental taps.
    private let minimumDuration: TimeInterval = 0.3

    init(history: HistoryStore) {
        self.history = history
        lastTranscript = history.latest?.text ?? ""
    }

    func start() {
        Task { _ = await MicrophoneRecorder.requestAccess() }
        startHotkey()
        observeSettings()
        reloadEngine()
        Task { [vad] in try? await vad.load() }
    }

    // MARK: Settings

    /// Reacts to settings that need more than a re-read: hotkey and model changes.
    private func observeSettings() {
        withObservationTracking {
            _ = settings.hotkey
            _ = settings.engine
            _ = settings.qwenLanguage
            _ = settings.cleanupHotkey
        } onChange: { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                self.monitor?.hotkey = self.settings.hotkey
                self.updateCleanupMonitor()
                if self.loadedID != self.settings.engine || self.loadedLanguage != self.settings.qwenLanguage {
                    self.reloadEngine()
                }
                self.observeSettings()
            }
        }
    }

    // MARK: Permissions

    /// Shows the macOS Accessibility alert, whose own "Open System Settings" button takes the
    /// user there. macOS only shows that alert once per app, so later clicks open Settings directly.
    /// Either way we poll and carry on as soon as access is granted.
    func requestAccessibility() {
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: "accessibilityPromptShown") {
            TextInserter.openAccessibilitySettings()
        } else {
            defaults.set(true, forKey: "accessibilityPromptShown")
            TextInserter.requestAccessibility()
        }
        pollForAccessibility()
    }

    /// Manual fallback for when the alert was dismissed.
    func openAccessibilitySettings() {
        TextInserter.openAccessibilitySettings()
        pollForAccessibility()
    }

    private func startHotkey() {
        hasAccessibility = TextInserter.hasAccessibility
        if monitor == nil {
            monitor = HotkeyMonitor(hotkey: settings.hotkey) { [weak self] event in
                self?.handle(event)
            }
        }
        // Creating an event tap without permission makes macOS show its own alert, which
        // then never goes away. Only try once access is granted; the menu offers a button.
        hotkeyActive = hasAccessibility && (monitor?.start() ?? false)
        if !hotkeyActive { pollForAccessibility() }
        updateCleanupMonitor()
    }

    /// Starts, retargets or stops the second tap for the cleanup key.
    private func updateCleanupMonitor() {
        guard let key = settings.cleanupHotkey, key != settings.hotkey, hotkeyActive else {
            cleanupMonitor?.stop()
            cleanupMonitor = nil
            return
        }
        if let cleanupMonitor {
            cleanupMonitor.hotkey = key
        } else {
            let m = HotkeyMonitor(hotkey: key) { [weak self] event in self?.handle(event, cleanup: true) }
            m.start()
            cleanupMonitor = m
        }
    }

    /// The event tap can only be created once Accessibility is granted, so retry until it is.
    private func pollForAccessibility() {
        guard permissionPoll == nil else { return }
        permissionPoll = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard let self else { return }
                if TextInserter.hasAccessibility {
                    self.hasAccessibility = true
                    if self.isPaused {
                        self.permissionPoll = nil
                        return
                    }
                    self.hotkeyActive = self.monitor?.start() ?? false
                    if self.hotkeyActive {
                        self.updateCleanupMonitor()
                        self.permissionPoll = nil
                        return
                    }
                }
            }
        }
    }

    /// Pauses or resumes dictation from the menu bar popup.
    func setPaused(_ paused: Bool) {
        guard paused != isPaused else { return }
        isPaused = paused
        if paused { cancelRecording() }
        setHotkeyPaused(paused)
    }

    /// Pauses the global hotkey, e.g. while the shortcut recorder listens for a new key.
    func setHotkeyPaused(_ paused: Bool) {
        if paused {
            monitor?.stop()
            cleanupMonitor?.stop()
            cleanupMonitor = nil
            hotkeyActive = false
        } else if !isPaused {
            startHotkey()
        }
    }

    // MARK: Engine

    private var loadedID: EngineID?
    private var loadedLanguage: String?

    private func reloadEngine() {
        engine = nil
        isEngineLoaded = false
        loadTask?.cancel()
        loadTask = nil
        _ = ensureEngine()
    }

    /// Returns the loading task for the selected engine, starting one if needed.
    @discardableResult
    private func ensureEngine() -> Task<(any TranscriptionEngine)?, Never> {
        if let engine { return Task { () -> (any TranscriptionEngine)? in engine } }
        if let loadTask { return loadTask }

        let id = settings.engine
        let language = settings.qwenLanguage
        let engine = EngineFactory.make(id, language: language)
        if state != .recording && state != .transcribing { state = .loadingModel(0) }

        let task = Task { [weak self] () -> (any TranscriptionEngine)? in
            do {
                try await engine.load { fraction in
                    Task { @MainActor in
                        guard let self, case .loadingModel = self.state else { return }
                        self.state = .loadingModel(fraction)
                    }
                }
            } catch {
                guard let self, id == self.settings.engine else { return nil }
                self.loadTask = nil
                self.state = .error("Couldn't load \(id.displayName): \(error.localizedDescription)")
                return nil
            }
            guard let self, id == self.settings.engine, language == self.settings.qwenLanguage else { return nil }
            self.engine = engine
            self.loadedID = id
            self.loadedLanguage = language
            self.isEngineLoaded = true
            self.loadTask = nil
            if case .loadingModel = self.state { self.state = .ready }
            if case .error = self.state { self.state = .ready }
            self.scheduleUnload()
            return engine
        }
        loadTask = task
        return task
    }

    /// Frees the model's memory after the chosen idle time. It reloads on the next dictation.
    private func scheduleUnload() {
        unloadTimer?.cancel()
        let seconds = settings.unloadAfter.rawValue
        guard seconds > 0 else { return }
        unloadTimer = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled, let self, self.state == .ready else { return }
            self.engine = nil
            self.isEngineLoaded = false
        }
    }

    // MARK: Hotkey

    private func handle(_ event: HotkeyMonitor.Event, cleanup: Bool = false) {
        switch event {
        case .pressed:
            if state == .recording {
                // The cleanup key pressed on top of the dictation key (e.g. Right ⌥ then Space): upgrade it.
                if cleanup, !cleanupThisRecording, settings.mode == .hold, !isLocked {
                    cleanupThisRecording = true
                    return
                }
                // Toggle mode, or a locked hold: this press ends the recording.
                if settings.mode == .toggle || isLocked { Task { await finishRecording() } }
                return
            }
            let isDoubleTap = lastTapRelease.map { Date().timeIntervalSince($0) < 0.4 } ?? false
            pressStarted = Date()
            cleanupThisRecording = cleanup || settings.cleanupEveryDictation
            beginRecording()
            if settings.mode == .hold, settings.doubleTapToLock, isDoubleTap { isLocked = true }
        case .released:
            guard settings.mode == .hold, !isLocked, state == .recording else { return }
            let held = pressStarted.map { Date().timeIntervalSince($0) } ?? 1
            lastTapRelease = held < minimumDuration ? Date() : nil
            Task { await finishRecording() }
        case .cancelled, .escape:
            cancelRecording()
        }
    }

    private func beginRecording() {
        switch state {
        case .ready, .error: break
        case .loadingModel:
            flashError("Still loading \(settings.engine.displayName)…")
            return
        default:
            return
        }
        guard hasAccessibility else {
            flashError("Talkey needs Accessibility access. Open the menu to grant it.")
            return
        }

        let recorder = MicrophoneRecorder(deviceUID: settings.microphoneUID)
        let chunks: AsyncStream<[Float]>
        do {
            chunks = try recorder.start()
        } catch {
            flashError("Microphone error: \(error.localizedDescription)")
            return
        }
        unloadTimer?.cancel()
        // Model unloaded to save memory? Start reloading now; recording doesn't wait for it.
        let streaming = engine as? any StreamingTranscriptionEngine
        if engine == nil { ensureEngine() }

        self.recorder = recorder
        streamingEngine = streaming
        partialText = ""
        levels = Array(repeating: 0, count: Self.levelCount)
        recordingStarted = Date()
        isLocked = false
        state = .recording
        hudPhase = settings.overlayStyle == .off ? .hidden : .listening
        monitor?.interceptsEscape = true
        sound("Tink")
        ducker.duck(settings.ducking)

        // One consumer reads the mic stream: it drives the waveform and feeds a streaming engine.
        let showLive = settings.overlayStyle == .live
        feeder = Task { [weak self] in
            if let streaming {
                try await streaming.beginStream { text in
                    guard showLive else { return }
                    Task { @MainActor in self?.partialText = text }
                }
            }
            for await chunk in chunks {
                let level = Self.level(of: chunk)
                self?.pushLevel(level)
                try await streaming?.append(chunk)
            }
        }
    }

    private func pushLevel(_ level: Float) {
        levels.removeFirst()
        levels.append(level)
    }

    /// RMS mapped to 0...1 on a rough dB scale, so normal speech fills the bars.
    nonisolated private static func level(of chunk: [Float]) -> Float {
        guard !chunk.isEmpty else { return 0 }
        let rms = (chunk.reduce(0) { $0 + $1 * $1 } / Float(chunk.count)).squareRoot()
        let db = 20 * log10(max(rms, 1e-6))
        return min(max((db + 50) / 40, 0), 1)
    }

    private func stopCapture() -> [Float] {
        let samples = recorder?.stop() ?? []
        recorder = nil
        ducker.restore()
        monitor?.interceptsEscape = false
        recordingStarted = nil
        isLocked = false
        return samples
    }

    private func cancelRecording() {
        guard state == .recording else { return }
        _ = stopCapture()
        feeder?.cancel()
        feeder = nil
        streamingEngine = nil
        partialText = ""
        state = .ready
        hudPhase = .hidden
        scheduleUnload()
    }

    private func finishRecording() async {
        guard state == .recording else { return }
        let samples = stopCapture()
        let feeder = self.feeder
        let streaming = streamingEngine
        self.feeder = nil
        streamingEngine = nil

        if Double(samples.count) / talkeySampleRate < minimumDuration {
            feeder?.cancel()
            partialText = ""
            state = .ready
            hudPhase = .hidden
            return
        }

        state = .transcribing
        if hudPhase != .hidden { hudPhase = .transcribing }
        sound("Pop")

        do {
            guard let engine = await ensureEngine().value else {
                throw TalkeyEngineError.notLoaded(settings.engine)
            }
            let result: TranscriptionResult
            if let streaming, let feeder {
                try await feeder.value
                result = try await streaming.endStream()
            } else {
                feeder?.cancel()
                var audio = samples
                if settings.voiceActivityDetection {
                    guard let speech = await vad.trim(samples) else {
                        // No speech at all: insert nothing rather than whatever the model imagines.
                        partialText = ""
                        state = .ready
                        hudPhase = .hidden
                        scheduleUnload()
                        return
                    }
                    audio = speech
                }
                result = try await engine.transcribe(audio)
            }
            partialText = ""
            let inserted = await deliver(result.text, samples: samples)
            state = .ready
            if hudPhase != .hidden {
                hudPhase = inserted ? .done : .hidden
                if inserted {
                    try? await Task.sleep(for: .milliseconds(700))
                    if hudPhase == .done { hudPhase = .hidden }
                }
            }
        } catch {
            partialText = ""
            state = .ready
            flashError("Transcription failed: \(error.localizedDescription)")
        }
        scheduleUnload()
    }

    /// Cleans up the transcript and inserts it. Returns false if there was nothing to insert.
    private func deliver(_ raw: String, samples: [Float]) async -> Bool {
        switch settings.postProcessor.process(raw) {
        case .scratchThat:
            TextInserter.deleteBackward(lastInsertedLength)
            lastInsertedLength = 0
            return true
        case .insert(var text):
            guard !text.isEmpty else { return false }
            if cleanupThisRecording {
                text = await polish(text)
            }
            lastTranscript = text
            history.add(text: text, rawText: raw, engine: settings.engine, samples: samples)
            let output = settings.trailingSpace && !text.hasSuffix("\n") ? text + " " : text
            await TextInserter.insert(
                output, method: settings.pasteMethod, clipboard: settings.clipboard, autoSubmit: settings.autoSubmit)
            lastInsertedLength = output.count
            return true
        }
    }

    /// Runs the selected Apple Intelligence prompt. Falls back to the plain text on any failure.
    private func polish(_ text: String) async -> String {
        if let reason = AICleanup.unavailableReason {
            NSLog("Talkey: cleanup skipped: \(reason)")
            return text
        }
        if hudPhase != .hidden { hudPhase = .polishing }
        do {
            return try await AICleanup.run(settings.selectedPrompt, on: text)
        } catch {
            NSLog("Talkey: cleanup failed: \(error)")
            return text
        }
    }

    // MARK: History

    /// Transcribes a saved recording again with the current model and cleanup settings.
    func retry(_ entry: HistoryEntry) async throws {
        guard let url = history.audioURL(for: entry) else { return }
        let samples = try PCM.load(url)
        guard let engine = await ensureEngine().value else { throw TalkeyEngineError.notLoaded(settings.engine) }
        let result = try await engine.transcribe(samples)
        let text: String
        switch settings.postProcessor.process(result.text) {
        case .insert(let cleaned): text = cleaned
        case .scratchThat: text = result.text
        }
        history.update(entry, text: text, rawText: result.text, engine: settings.engine)
        scheduleUnload()
    }

    // MARK: Helpers

    private func flashError(_ message: String) {
        NSSound.beep()
        hudPhase = .error(message)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            if case .error = self.hudPhase { self.hudPhase = .hidden }
        }
    }

    func copyLastTranscript() {
        copy(lastTranscript)
    }

    func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    /// The menu bar icon: the current state, or a pause symbol while paused and idle.
    var menuBarSymbol: String {
        isPaused && state == .ready ? "pause.circle" : state.symbol
    }

    /// The popup's headline: the current state, or "Paused" while paused and idle.
    var statusLabel: String {
        isPaused && state == .ready ? "Paused" : state.label
    }

    private func sound(_ name: String) {
        guard settings.playSounds, let sound = NSSound(named: NSSound.Name(name)) else { return }
        if let uid = settings.soundOutputUID { sound.playbackDeviceIdentifier = uid }
        sound.play()
    }
}
