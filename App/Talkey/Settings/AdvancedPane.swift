import SwiftUI
import TalkeyCore

struct AdvancedPane: View {
    @Bindable private var settings = SettingsStore.shared

    var body: some View {
        Form {
            Section("App") {
                Toggle(isOn: $settings.launchAtLogin) {
                    Text("Open at login")
                    Text("Runs quietly in the menu bar")
                }
                Toggle(isOn: $settings.showMenuBarIcon) {
                    Text("Show menu bar icon")
                    Text("When hidden, open Talkey again from Finder or Spotlight to see Settings")
                }
            }

            Section("Overlay") {
                Picker("While recording", selection: $settings.overlayStyle) {
                    ForEach(SettingsStore.OverlayStyle.allCases, id: \.self) { Text($0.displayName).tag($0) }
                }
                Picker("Position", selection: $settings.overlayPosition) {
                    ForEach(SettingsStore.OverlayPosition.allCases, id: \.self) { Text($0.displayName).tag($0) }
                }
                .disabled(settings.overlayStyle == .off)
            }

            Section("Output") {
                Picker(selection: $settings.pasteMethod) {
                    ForEach(TextInserter.Method.allCases, id: \.self) { Text($0.displayName).tag($0) }
                } label: {
                    Text("Insert text by")
                    Text("Typing is slower but works in apps that block paste")
                }
                if settings.pasteMethod == .paste {
                    Picker("Clipboard", selection: $settings.clipboard) {
                        ForEach(TextInserter.ClipboardHandling.allCases, id: \.self) { Text($0.displayName).tag($0) }
                    }
                }
                Picker(selection: $settings.autoSubmit) {
                    ForEach(TextInserter.AutoSubmit.allCases, id: \.self) { Text($0.displayName).tag($0) }
                } label: {
                    Text("After inserting")
                    Text("Sends the message in chat apps")
                }
                Toggle("Add a space after each dictation", isOn: $settings.trailingSpace)
            }
        }
        .formStyle(.grouped)
    }
}
