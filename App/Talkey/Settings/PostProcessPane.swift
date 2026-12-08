import SwiftUI
import TalkeyCore

struct PostProcessPane: View {
    let controller: DictationController
    @Bindable private var settings = SettingsStore.shared
    @State private var sample = "um so I think we should uh move the meeting to like thursday at two thirty"
    @State private var sampleOutput = ""
    @State private var running = false
    @State private var confirmDelete = false

    private var unavailable: String? { AICleanup.unavailableReason }

    /// Binding to the prompt being edited.
    private var promptIndex: Int? {
        settings.cleanupPrompts.firstIndex { $0.id == settings.selectedPrompt.id }
    }

    var body: some View {
        Form {
            if let unavailable {
                Section {
                    Label(unavailable, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
            }

            Section {
                Toggle(isOn: $settings.cleanupEveryDictation) {
                    Text("Clean up every dictation")
                    Text("Rewrites each transcript with Apple Intelligence, on this Mac. Adds a moment before text appears.")
                }
                .settingAnchor("postProcess.every")
                SettingRow(title: "Dictate with cleanup", detail: "A second key that always cleans up, whatever the setting above") {
                    ShortcutRecorder(hotkey: $settings.cleanupHotkey, defaultHotkey: nil, controller: controller)
                }
                .settingAnchor("postProcess.hotkey")
            }
            .disabled(unavailable != nil)

            Section("Prompt") {
                Picker("Use", selection: Binding(
                    get: { settings.selectedPrompt.id },
                    set: { settings.selectedPromptID = $0 }
                )) {
                    ForEach(settings.cleanupPrompts) { Text($0.name).tag($0.id) }
                }
                .settingAnchor("postProcess.prompt")
                if let i = promptIndex {
                    TextField("Name", text: $settings.cleanupPrompts[i].name)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Instructions")
                        TextEditor(text: $settings.cleanupPrompts[i].instructions)
                            .font(.body)
                            .frame(minHeight: 140)
                            .scrollContentBackground(.hidden)
                            .padding(6)
                            .background(.background.secondary, in: .rect(cornerRadius: 6))
                        Text("Put ${output} where the transcript should go.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                HStack {
                    Button("New Prompt") {
                        let prompt = CleanupPrompt(name: "New prompt", instructions: "Rewrite this dictation:\n\n${output}")
                        settings.cleanupPrompts.append(prompt)
                        settings.selectedPromptID = prompt.id
                    }
                    Button("Delete", role: .destructive) { confirmDelete = true }
                        .disabled(settings.cleanupPrompts.count <= 1)
                    Spacer()
                    Button("Restore Defaults") {
                        settings.cleanupPrompts = CleanupPrompt.defaults
                        settings.selectedPromptID = CleanupPrompt.defaults[0].id
                    }
                }
            }

            Section("Try it") {
                TextField("Sample text", text: $sample, axis: .vertical)
                    .lineLimit(2...4)
                    .settingAnchor("postProcess.try")
                HStack {
                    Button(running ? "Running…" : "Run Prompt") { runSample() }
                        .disabled(running || unavailable != nil || sample.isEmpty)
                    if running { ProgressView().controlSize(.small) }
                }
                if !sampleOutput.isEmpty {
                    Text(sampleOutput)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog("Delete “\(settings.selectedPrompt.name)”?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) {
                let id = settings.selectedPrompt.id
                settings.cleanupPrompts.removeAll { $0.id == id }
                settings.selectedPromptID = settings.cleanupPrompts.first?.id
            }
        }
    }

    private func runSample() {
        running = true
        sampleOutput = ""
        let prompt = settings.selectedPrompt
        let text = sample
        Task {
            do {
                sampleOutput = try await AICleanup.run(prompt, on: text)
            } catch {
                sampleOutput = "Failed: \(error.localizedDescription)"
            }
            running = false
        }
    }
}
