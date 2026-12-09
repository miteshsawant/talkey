import SwiftUI
import TalkeyCore

struct ModelsPane: View {
    let models: ModelManager
    @Bindable private var settings = SettingsStore.shared
    @State private var confirmDelete: EngineID?

    var body: some View {
        Form {
            Section {
                ForEach(EngineID.allCases, id: \.self) { id in
                    ModelCard(
                        id: id, status: models.status[id] ?? .notDownloaded, isActive: settings.engine == id,
                        use: { settings.engine = id },
                        download: { models.download(id) },
                        delete: { confirmDelete = id })
                    .settingAnchor("models.\(id.rawValue)")
                }
            } footer: {
                Text("Models run entirely on this Mac. Nothing you say leaves it.")
            }

            if settings.engine == .qwen3ASR {
                Section("Qwen3-ASR") {
                    Picker("Language", selection: $settings.qwenLanguage) {
                        Text("Detect automatically").tag(String?.none)
                        ForEach(EngineID.qwenLanguages, id: \.self) { Text($0).tag(String?.some($0)) }
                    }
                    .settingAnchor("models.language")
                }
            }

            if settings.engine == .omnilingual {
                Section {
                    Picker("Language", selection: $settings.omniLanguage) {
                        ForEach(IndicLanguage.allCases, id: \.self) { Text($0.displayName).tag(IndicLanguage?.some($0)) }
                        Divider()
                        Text("Any script (no filter)").tag(IndicLanguage?.none)
                    }
                    .settingAnchor("models.omniLanguage")
                    Toggle(isOn: $settings.omniAllowLatin) {
                        Text("Keep English words in English letters")
                        Text("For mixed speech such as Hinglish. Off writes everything in the language's script")
                    }
                    .disabled(settings.omniLanguage == nil)
                    .settingAnchor("models.omniLatin")
                } header: {
                    Text("Omnilingual ASR")
                } footer: {
                    Text("The model can drift into a neighbouring script, such as Hindi into Urdu. Picking a language keeps its output in that language's script.")
                }
            }

            Section("Transcription") {
                Toggle(isOn: $settings.voiceActivityDetection) {
                    Text("Voice activity detection")
                    Text("Trims silence and ignores recordings with no speech, so nothing made-up gets typed")
                }
                .settingAnchor("models.vad")
            }

            Section("Memory") {
                Picker(selection: $settings.unloadAfter) {
                    ForEach(SettingsStore.UnloadAfter.allCases, id: \.self) { Text($0.displayName).tag($0) }
                } label: {
                    Text("Unload model when idle")
                    Text("Frees memory; the next dictation takes a second longer to start")
                }
                .settingAnchor("models.unload")
            }
        }
        .formStyle(.grouped)
        .onAppear { models.refresh() }
        .confirmationDialog(
            "Delete \(confirmDelete?.displayName ?? "")?", isPresented: .init(get: { confirmDelete != nil }, set: { if !$0 { confirmDelete = nil } })
        ) {
            Button("Delete", role: .destructive) {
                if let id = confirmDelete { models.delete(id) }
                confirmDelete = nil
            }
        } message: {
            Text("You can download it again later.")
        }
    }
}

private struct ModelCard: View {
    let id: EngineID
    let status: ModelManager.Status
    let isActive: Bool
    let use: () -> Void
    let download: () -> Void
    let delete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(id.displayName).font(.headline)
                    if isActive {
                        Label("Active", systemImage: "checkmark")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 7).padding(.vertical, 2)
                            .background(.tint.opacity(0.18), in: .capsule)
                            .foregroundStyle(.tint)
                    } else if id.info.recommended {
                        Text("Recommended")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 7).padding(.vertical, 2)
                            .background(.green.opacity(0.18), in: .capsule)
                            .foregroundStyle(.green)
                    }
                }
                Text(id.info.summary).foregroundStyle(.secondary)
                HStack(spacing: 14) {
                    Label(id.info.languages, systemImage: "globe")
                    if id.supportsStreaming { Label("Live text", systemImage: "waveform") }
                    Label(sizeLabel, systemImage: "internaldrive")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 8) {
                Meter(label: "Accuracy", value: id.info.accuracy)
                Meter(label: "Speed", value: id.info.speed)
                actions.padding(.top, 2)
            }
        }
        .padding(.vertical, 6)
    }

    private var sizeLabel: String {
        if case .downloaded(let bytes) = status, bytes > 0 {
            return ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
        }
        return id.info.downloadSize
    }

    @ViewBuilder
    private var actions: some View {
        switch status {
        case .notDownloaded:
            HStack {
                Button("Download", action: download)
                if !isActive { Button("Use", action: use).buttonStyle(.borderedProminent) }
            }
        case .downloading(let p):
            ProgressView(value: p) { Text("Downloading \(Int(p * 100))%").font(.caption) }
                .frame(width: 140)
        case .downloaded:
            HStack {
                Button("Delete", role: .destructive, action: delete)
                    .disabled(isActive)
                    .help(isActive ? "Switch to another model before deleting this one" : "")
                if !isActive { Button("Use", action: use).buttonStyle(.borderedProminent) }
            }
        case .failed(let message):
            HStack {
                Text(message).font(.caption).foregroundStyle(.red).lineLimit(2).frame(maxWidth: 160)
                Button("Retry", action: download)
            }
        }
    }
}

private struct Meter: View {
    let label: String
    let value: Double

    var body: some View {
        HStack(spacing: 8) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Capsule().fill(.quaternary)
                .frame(width: 64, height: 5)
                .overlay(alignment: .leading) {
                    Capsule().fill(.tint).frame(width: 64 * value, height: 5)
                }
        }
    }
}
