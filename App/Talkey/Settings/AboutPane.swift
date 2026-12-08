import AppKit
import SwiftUI

struct AboutPane: View {
    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }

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
                        Text("Talkey").font(.title2.weight(.semibold))
                        Text("Push-to-talk dictation, fully on your Mac").foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
                LabeledContent("Version", value: version)
            }

            Section {
                LabeledContent("Source code") {
                    Link("View on GitHub", destination: URL(string: "https://github.com/miteshsawant/talkey")!)
                }
                LabeledContent("App data") {
                    Button("Show in Finder") {
                        try? FileManager.default.createDirectory(at: dataFolder, withIntermediateDirectories: true)
                        NSWorkspace.shared.activateFileViewerSelecting([dataFolder])
                    }
                }
            }

            Section("Acknowledgments") {
                Text("Speech recognition by FluidAudio (Parakeet, Nemotron) and speech-swift (Qwen3-ASR). Models from NVIDIA and Alibaba Qwen. Inspired by Handy.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
