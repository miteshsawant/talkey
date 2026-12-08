import SwiftUI

/// Version info read from Info.plist. Beta builds carry `TalkeyReleaseChannel = beta`.
enum AppVersion {
    private static var info: [String: Any] { Bundle.main.infoDictionary ?? [:] }

    static var marketing: String { info["CFBundleShortVersionString"] as? String ?? "0.0.0" }
    static var build: String { info["CFBundleVersion"] as? String ?? "0" }
    static var channel: String? { info["TalkeyReleaseChannel"] as? String }
    static var isBeta: Bool { channel?.lowercased() == "beta" }

    /// "0.1.0 beta (1)", or "1.0.0 (12)" for a stable build.
    static var full: String {
        isBeta ? "\(marketing) beta (\(build))" : "\(marketing) (\(build))"
    }
}

/// Small capsule that marks beta builds.
struct BetaBadge: View {
    var body: some View {
        Text("BETA")
            .font(.caption2.weight(.semibold))
            .tracking(0.5)
            .foregroundStyle(.orange)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.orange.opacity(0.15), in: Capsule())
            .accessibilityLabel("Beta")
    }
}
