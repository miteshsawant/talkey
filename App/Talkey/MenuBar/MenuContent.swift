import SwiftUI
import TalkeyCore

/// The popup under the menu bar icon: status, the dictation key, recent transcripts and quick settings.
struct MenuContent: View {
    let controller: DictationController
    @Bindable private var settings = SettingsStore.shared
    @State private var inputs: [AudioDevice] = AudioDevices.inputs()

    private static let recentCount = 5

    private var needsAccess: Bool {
        !controller.hasAccessibility || (!controller.hotkeyActive && !controller.isPaused)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            StatusHeader(controller: controller, microphoneName: microphoneName)

            if needsAccess {
                AccessCard(controller: controller)
            } else {
                HotkeyHint(controller: controller, settings: settings)
            }

            RecentSection(controller: controller, entries: controller.history.recent(Self.recentCount))

            QuickSettings(controller: controller, settings: settings, inputs: inputs)

            HStack {
                Button("Settings…") { SettingsWindowController.shared.show() }
                    .keyboardShortcut(",")
                Spacer()
                Button("Quit Talkey") { NSApplication.shared.terminate(nil) }
                    .keyboardShortcut("q")
            }
            .buttonStyle(.glass)
            .controlSize(.regular)
        }
        .padding(14)
        .frame(width: 320)
        .onAppear { inputs = AudioDevices.inputs() }
    }

    private var microphoneName: String {
        guard let uid = settings.microphoneUID else { return "System microphone" }
        return inputs.first { $0.uid == uid }?.name ?? "System microphone"
    }
}

// MARK: - Status

private struct StatusHeader: View {
    let controller: DictationController
    let microphoneName: String

    private var tint: Color {
        switch controller.state {
        case .recording: .red
        case .error: .orange
        case .transcribing, .loadingModel: .accentColor
        case .ready: controller.isPaused ? .secondary : .accentColor
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: controller.menuBarSymbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(controller.state == .recording ? .white : tint)
                .symbolEffect(.pulse, isActive: controller.state == .recording)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 34, height: 34)
                .background(
                    Circle().fill(controller.state == .recording ? AnyShapeStyle(.red) : AnyShapeStyle(tint.opacity(0.15))))

            VStack(alignment: .leading, spacing: 1) {
                Text(controller.statusLabel)
                    .font(.headline)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(SettingsStore.shared.engine.shortName) · \(microphoneName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 4)

            if controller.state == .recording, let started = controller.recordingStarted {
                Text(started, style: .timer)
                    .font(.callout.monospacedDigit())
                    .foregroundStyle(.red)
            } else if AppVersion.isBeta {
                BetaBadge()
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct AccessCard: View {
    let controller: DictationController

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Talkey needs Accessibility access to notice the dictation key in any app and paste your words. Nothing else uses it.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Grant Access…") { controller.requestAccessibility() }
                    .buttonStyle(.glassProminent)
                Button("Open Settings") { controller.openAccessibilitySettings() }
                    .buttonStyle(.link)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.12), in: .rect(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Hotkey

private struct HotkeyHint: View {
    let controller: DictationController
    let settings: SettingsStore

    var body: some View {
        HStack(spacing: 6) {
            if controller.isPaused {
                Text("Dictation is paused.")
            } else if settings.mode == .hold {
                Text("Hold")
                Keycap(settings.hotkey.shortName)
                Text("and talk")
            } else {
                Text("Press")
                Keycap(settings.hotkey.shortName)
                Text("to start and stop")
            }
            Spacer(minLength: 0)
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .combine)
    }
}

/// A key drawn like a keyboard key, e.g. "Right ⌥".
struct Keycap: View {
    let label: String
    init(_ label: String) { self.label = label }

    var body: some View {
        Text(label)
            .font(.callout.weight(.medium))
            .foregroundStyle(.primary)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(.fill.tertiary, in: .rect(cornerRadius: 6, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(.separator, lineWidth: 0.5))
            .shadow(color: .black.opacity(0.12), radius: 0, y: 1)
    }
}

// MARK: - Recent transcripts

private struct RecentSection: View {
    let controller: DictationController
    let entries: [HistoryEntry]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Recent")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if !entries.isEmpty {
                    Button("Show All") { SettingsWindowController.shared.show(.history) }
                        .buttonStyle(.link)
                        .font(.subheadline)
                }
            }
            .padding(.horizontal, 4)

            VStack(spacing: 2) {
                if entries.isEmpty {
                    Text("Your dictations show up here.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                } else {
                    ForEach(entries) { entry in
                        RecentRow(entry: entry) { controller.copy(entry.text) }
                    }
                }
            }
            .padding(4)
            .background(.fill.quinary, in: .rect(cornerRadius: 14, style: .continuous))
        }
    }
}

private struct RecentRow: View {
    let entry: HistoryEntry
    let copy: () -> Void
    @State private var hovering = false
    @State private var copied = false

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.text)
                    .font(.callout)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(entry.date, format: .relative(presentation: .named))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Button(action: copyNow) {
                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 16, height: 16)
            }
            .buttonStyle(.borderless)
            .foregroundStyle(copied ? AnyShapeStyle(.green) : AnyShapeStyle(.secondary))
            .opacity(hovering || copied ? 1 : 0.35)
            .help("Copy")
            .accessibilityLabel("Copy transcript")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            hovering ? AnyShapeStyle(.fill.tertiary) : AnyShapeStyle(.clear),
            in: .rect(cornerRadius: 10, style: .continuous))
        .contentShape(.rect)
        .onHover { hovering = $0 }
        .onTapGesture(count: 2, perform: copyNow)
        .help(entry.text)
    }

    private func copyNow() {
        copy()
        copied = true
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            copied = false
        }
    }
}

// MARK: - Quick settings

private struct QuickSettings: View {
    let controller: DictationController
    @Bindable var settings: SettingsStore
    let inputs: [AudioDevice]

    private var cleanupUnavailable: String? { AICleanup.unavailableReason }

    var body: some View {
        VStack(spacing: 0) {
            row("Model", systemImage: "waveform") {
                Picker("Model", selection: $settings.engine) {
                    ForEach(EngineID.allCases, id: \.self) { Text($0.shortName).tag($0) }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .fixedSize()
            }
            Divider().padding(.leading, 34)
            row("Microphone", systemImage: "mic") {
                Picker("Microphone", selection: $settings.microphoneUID) {
                    Text("System default").tag(String?.none)
                    ForEach(inputs) { Text($0.name).tag(String?.some($0.uid)) }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(maxWidth: 160)
                .fixedSize(horizontal: false, vertical: true)
            }
            Divider().padding(.leading, 34)
            row("AI cleanup", systemImage: "sparkles") {
                Toggle("AI cleanup", isOn: $settings.cleanupEveryDictation)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .disabled(cleanupUnavailable != nil)
            }
            .help(cleanupUnavailable ?? "Rewrite every dictation with Apple Intelligence")
            Divider().padding(.leading, 34)
            row("Pause dictation", systemImage: "pause.circle") {
                Toggle("Pause dictation", isOn: Binding(
                    get: { controller.isPaused },
                    set: { controller.setPaused($0) }))
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(.fill.quinary, in: .rect(cornerRadius: 14, style: .continuous))
    }

    private func row<Control: View>(
        _ title: String, systemImage: String, @ViewBuilder control: () -> Control
    ) -> some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .foregroundStyle(.secondary)
                .frame(width: 18)
            Text(title)
            Spacer(minLength: 8)
            control()
        }
        .font(.callout)
        .frame(minHeight: 32)
    }
}
