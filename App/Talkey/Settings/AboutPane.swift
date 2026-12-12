import AppKit
import SwiftUI

struct AboutPane: View {
    private var dataFolder: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Talkey", isDirectory: true)
    }

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable().frame(width: 56, height: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("Talkey").font(.title2.weight(.semibold))
                            if AppVersion.isBeta { BetaBadge() }
                        }
                        Text("Push-to-talk dictation, fully on your Mac").foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
                LabeledContent("Version", value: AppVersion.full)
                    .settingAnchor("about.version")
            }

            Section {
                if AppVersion.isBeta {
                    LabeledContent("Beta feedback") {
                        Link("Report an Issue", destination: URL(string: "https://github.com/miteshsawant/talkey/issues/new")!)
                    }
                    .settingAnchor("about.feedback")
                }
                LabeledContent("Contact") {
                    Link("apps@miteshsawant.com", destination: URL(string: "mailto:apps@miteshsawant.com")!)
                }
                .settingAnchor("about.contact")
                LabeledContent("Source code") {
                    Link("View on GitHub", destination: URL(string: "https://github.com/miteshsawant/talkey")!)
                }
                LabeledContent("App data") {
                    Button("Show in Finder") {
                        try? FileManager.default.createDirectory(at: dataFolder, withIntermediateDirectories: true)
                        NSWorkspace.shared.activateFileViewerSelecting([dataFolder])
                    }
                }
                .settingAnchor("about.data")
            }

            Section("Acknowledgments") {
                Text("Speech recognition by FluidAudio (Parakeet, Nemotron) and speech-swift (Qwen3-ASR, Omnilingual ASR). Models from NVIDIA, Alibaba Qwen and Meta. Inspired by Handy.")
                    .foregroundStyle(.secondary)
                LabeledContent("Open source licenses") {
                    Button("Show Licenses") {
                        if let url = Bundle.main.url(forResource: "Acknowledgements", withExtension: "txt") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                }
                .settingAnchor("about.licenses")
            }
        }
        .formStyle(.grouped)
    }
}
