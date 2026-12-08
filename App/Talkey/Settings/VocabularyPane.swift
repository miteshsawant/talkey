import SwiftUI
import TalkeyCore

struct VocabularyPane: View {
    @Bindable private var settings = SettingsStore.shared
    @State private var newWord = ""
    @State private var heard = ""
    @State private var written = ""

    var body: some View {
        Form {
            Section {
                HStack {
                    TextField("Add a word or name", text: $newWord)
                        .onSubmit(addWord)
                    Button("Add", action: addWord)
                        .disabled(newWord.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .settingAnchor("vocabulary.words")
                if !settings.customWords.isEmpty {
                    FlowTags(items: settings.customWords) { word in
                        settings.customWords.removeAll { $0 == word }
                    }
                }
            } header: {
                Text("Custom words")
            } footer: {
                Text("Names and jargon spelled your way. Close mishearings are corrected, like “Talky” to “Talkey”.")
            }

            Section {
                HStack {
                    TextField("When I say", text: $heard)
                    Image(systemName: "arrow.right").foregroundStyle(.secondary)
                    TextField("Write", text: $written)
                        .onSubmit(addReplacement)
                    Button("Add", action: addReplacement)
                        .disabled(heard.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .settingAnchor("vocabulary.replacements")
                ForEach(settings.replacements, id: \.self) { r in
                    HStack {
                        Text(r.heard)
                        Image(systemName: "arrow.right").foregroundStyle(.secondary)
                        Text(r.written).fontWeight(.medium)
                        Spacer()
                        Button {
                            settings.replacements.removeAll { $0 == r }
                        } label: {
                            Image(systemName: "minus.circle.fill").foregroundStyle(.secondary)
                        }
                        .buttonStyle(.borderless)
                    }
                }
            } header: {
                Text("Replacements")
            } footer: {
                Text("Exact swaps for phrases the model keeps getting wrong, or shortcuts like “my email”.")
            }

            Section("Cleanup") {
                Toggle(isOn: $settings.removeFillers) {
                    Text("Remove filler words")
                    Text("Drops “um”, “uh” and similar")
                }
                .settingAnchor("vocabulary.fillers")
                Toggle(isOn: $settings.spokenCommands) {
                    Text("Spoken commands")
                    Text("“New line”, “new paragraph”, and “scratch that” to delete what was just inserted")
                }
                .settingAnchor("vocabulary.commands")
            }
        }
        .formStyle(.grouped)
    }

    private func addWord() {
        let word = newWord.trimmingCharacters(in: .whitespaces)
        guard !word.isEmpty, !settings.customWords.contains(word) else { return }
        settings.customWords.append(word)
        newWord = ""
    }

    private func addReplacement() {
        let h = heard.trimmingCharacters(in: .whitespaces)
        guard !h.isEmpty else { return }
        settings.replacements.append(.init(heard: h, written: written.trimmingCharacters(in: .whitespaces)))
        heard = ""
        written = ""
    }
}

/// Removable tags that wrap onto new lines.
private struct FlowTags: View {
    let items: [String]
    let remove: (String) -> Void

    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(items, id: \.self) { item in
                HStack(spacing: 4) {
                    Text(item)
                    Button {
                        remove(item)
                    } label: {
                        Image(systemName: "xmark").font(.caption2.weight(.bold))
                    }
                    .buttonStyle(.borderless)
                }
                .padding(.horizontal, 9).padding(.vertical, 4)
                .background(.quaternary, in: .capsule)
            }
        }
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.last.map { $0.y + $0.height } ?? 0
        return CGSize(width: proposal.width ?? rows.map(\.maxX).max() ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrange(width: bounds.width, subviews: subviews)
        for row in rows {
            for (index, x) in zip(row.indices, row.xs) {
                subviews[index].place(
                    at: CGPoint(x: bounds.minX + x, y: bounds.minY + row.y), proposal: .unspecified)
            }
        }
    }

    private struct Row {
        var indices: [Int] = []
        var xs: [CGFloat] = []
        var y: CGFloat = 0
        var height: CGFloat = 0
        var maxX: CGFloat = 0
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        var x: CGFloat = 0
        for (i, view) in subviews.enumerated() {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                let last = rows[rows.count - 1]
                rows.append(Row(y: last.y + last.height + spacing))
                x = 0
            }
            rows[rows.count - 1].indices.append(i)
            rows[rows.count - 1].xs.append(x)
            rows[rows.count - 1].height = max(rows[rows.count - 1].height, size.height)
            x += size.width + spacing
            rows[rows.count - 1].maxX = x - spacing
        }
        return rows
    }
}
