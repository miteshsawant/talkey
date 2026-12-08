import AppKit
import Observation
import TalkeyCore

/// Runs the dictation loop: hotkey down → record → hotkey up → transcribe → paste.
@MainActor
@Observable
final class DictationController {
    enum State: Equatable {
        case loadingModel(Double)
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

    private(set) var state: State = .loadingModel(0)
    private(set) var lastTranscript = ""
    /// Live text from a streaming engine while recording.
    private(set) var partialText = ""
    private(set) var hasAccessibility = TextInserter.hasAccessibility
    private(set) var hotkeyActive = false

    var engineID: EngineID {
        didSet {
            guard engineID != oldValue else { return }
            AppSettings.engine = engineID
            Task { await loadEngine() }
        }
    }
    var hotkey: Hotkey {
        didSet {
            AppSettings.hotkey = hotkey
            monitor?.hotkey = hotkey
        }
    }
    var mode: ActivationMode {
        didSet { AppSettings.mode = mode }
    }
    var playSounds: Bool {
        didSet { AppSettings.playSounds = playSounds }
    }

    private var engine: (any TranscriptionEngine)?
    private var recorder: MicrophoneRecorder?
    private var feeder: Task<Void, Error>?
    private var monitor: HotkeyMonitor?
    private var permissionPoll: Task<Void, Never>?

    /// Clips shorter than this are treated as accidental taps.
    private let minimumDuration: TimeInterval = 0.3

    init() {
        engineID = AppSettings.engine
        hotkey = AppSettings.hotkey
        mode = AppSettings.mode
        playSounds = AppSettings.playSounds
    }

    func start() {
        Task { _ = await MicrophoneRecorder.requestAccess() }
        startHotkey()
        Task { await loadEngine() }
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
            monitor = HotkeyMonitor(hotkey: hotkey) { [weak self] event in
                self?.handle(event)
            }
        }
        // Creating an event tap without permission makes macOS show its own alert, which
        // then never goes away. Only try once access is granted; the menu offers a button.
        hotkeyActive = hasAccessibility && (monitor?.start() ?? false)
        if !hotkeyActive { pollForAccessibility() }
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
                    self.hotkeyActive = self.monitor?.start() ?? false
                    if self.hotkeyActive {
                        self.permissionPoll = nil
                        return
                    }
                }
            }
        }
    }

    // MARK: Engine

    private func loadEngine() async {
        let id = engineID
        let engine = EngineFactory.make(id)
        state = .loadingModel(0)
        do {
            try await engine.load { [weak self] fraction in
                Task { @MainActor in
                    guard let self, case .loadingModel = self.state else { return }
                    self.state = .loadingModel(fraction)
                }
            }
            guard id == engineID else { return }  // User switched again while loading.
            self.engine = engine
            state = .ready
        } catch {
            guard id == engineID else { return }
            state = .error("Couldn't load \(id.displayName): \(error.localizedDescription)")
        }
    }

    // MARK: Hotkey

    private func handle(_ event: HotkeyMonitor.Event) {
        switch (event, mode) {
        case (.pressed, .hold):
            beginRecording()
        case (.released, .hold):
            Task { await finishRecording() }
        case (.pressed, .toggle):
            if state == .recording {
                Task { await finishRecording() }
            } else {
                beginRecording()
            }
        case (.released, .toggle):
            break
        case (.cancelled, _):
            cancelRecording()
        }
    }

    private func beginRecording() {
        guard state == .ready, let engine else {
            if case .error = state { NSSound.beep() }
            return
        }
        let recorder = MicrophoneRecorder()
        let chunks: AsyncStream<[Float]>
        do {
            chunks = try recorder.start()
        } catch {
            state = .error("Microphone error: \(error.localizedDescription)")
            return
        }
        self.recorder = recorder
        partialText = ""
        state = .recording
        sound("Tink")

        if let streaming = engine as? any StreamingTranscriptionEngine {
            feeder = Task { [weak self] in
                try await streaming.beginStream { text in
                    Task { @MainActor in self?.partialText = text }
                }
                for await chunk in chunks { try await streaming.append(chunk) }
            }
        }
    }

    private func cancelRecording() {
        guard state == .recording else { return }
        recorder?.stop()
        recorder = nil
        feeder?.cancel()
        feeder = nil
        partialText = ""
        state = .ready
    }

    private func finishRecording() async {
        guard state == .recording, let recorder, let engine else { return }
        let samples = recorder.stop()
        self.recorder = nil
        state = .transcribing
        sound("Pop")

        do {
            let result: TranscriptionResult
            if let streaming = engine as? any StreamingTranscriptionEngine, let feeder {
                try await feeder.value
                self.feeder = nil
                result = try await streaming.endStream()
            } else {
                guard Double(samples.count) / talkeySampleRate >= minimumDuration else {
                    state = .ready
                    return
                }
                result = try await engine.transcribe(samples)
            }
            partialText = ""
            let text = result.text.trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty {
                lastTranscript = text
                await TextInserter.insert(text + " ")
            }
            state = .ready
        } catch {
            feeder = nil
            partialText = ""
            state = .error("Transcription failed: \(error.localizedDescription)")
            try? await Task.sleep(for: .seconds(3))
            if case .error = state { state = .ready }
        }
    }

    // MARK: Helpers

    func copyLastTranscript() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(lastTranscript, forType: .string)
    }

    private func sound(_ name: String) {
        guard playSounds else { return }
        NSSound(named: NSSound.Name(name))?.play()
    }
}

/// UserDefaults-backed settings.
enum AppSettings {
    private static var defaults: UserDefaults { .standard }

    static var engine: EngineID {
        get { defaults.string(forKey: "engine").flatMap(EngineID.init(rawValue:)) ?? .parakeetV3 }
        set { defaults.set(newValue.rawValue, forKey: "engine") }
    }
    static var hotkey: Hotkey {
        get { defaults.string(forKey: "hotkey").flatMap(Hotkey.init(storageKey:)) ?? .default }
        set { defaults.set(newValue.storageKey, forKey: "hotkey") }
    }
    static var mode: ActivationMode {
        get { defaults.string(forKey: "mode").flatMap(ActivationMode.init(rawValue:)) ?? .hold }
        set { defaults.set(newValue.rawValue, forKey: "mode") }
    }
    static var playSounds: Bool {
        get { defaults.object(forKey: "playSounds") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "playSounds") }
    }
}
