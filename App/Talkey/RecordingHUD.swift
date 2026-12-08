import AppKit
import SwiftUI
import TalkeyCore

/// Floating, non-activating panel at the bottom of the screen that shows dictation state.
/// It never takes focus, so the text still lands in the app you were typing in.
@MainActor
final class RecordingHUDController {
    private let panel: NSPanel
    private let controller: DictationController
    private static let size = NSSize(width: 520, height: 160)

    init(controller: DictationController) {
        self.controller = controller
        panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: Self.size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        let host = NSHostingView(rootView: RecordingHUDView(controller: controller))
        host.sizingOptions = []
        panel.contentView = host
        observe()
    }

    /// Re-runs whenever `hudPhase` changes.
    private func observe() {
        withObservationTracking {
            _ = controller.hudPhase
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.update()
                self?.observe()
            }
        }
    }

    private func update() {
        if controller.hudPhase == .hidden {
            // Let the SwiftUI exit transition play before ordering out.
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(250))
                if self.controller.hudPhase == .hidden { self.panel.orderOut(nil) }
            }
        } else if !panel.isVisible {
            position()
            panel.orderFrontRegardless()
        }
    }

    /// Bottom center of the screen that has the mouse, above the Dock.
    private func position() {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        guard let visible = screen?.visibleFrame else { return }
        let origin = NSPoint(x: visible.midX - Self.size.width / 2, y: visible.minY + 24)
        panel.setFrame(NSRect(origin: origin, size: Self.size), display: false)
    }
}

struct RecordingHUDView: View {
    let controller: DictationController
    @Namespace private var glass
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack {
            Spacer(minLength: 0)
            if controller.hudPhase != .hidden {
                GlassEffectContainer {
                    capsule
                        .glassEffectID("hud", in: glass)
                }
                .transition(reduceMotion ? .opacity : .scale(scale: 0.85, anchor: .bottom).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .animation(reduceMotion ? .easeInOut(duration: 0.15) : .spring(duration: 0.35, bounce: 0.2), value: controller.hudPhase)
        .animation(reduceMotion ? nil : .smooth(duration: 0.2), value: controller.partialText)
    }

    @ViewBuilder
    private var capsule: some View {
        let shape = RoundedRectangle(cornerRadius: controller.partialText.isEmpty ? 26 : 22, style: .continuous)
        content
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .frame(minHeight: 48)
            .modifier(HUDBackground(shape: shape, reduceTransparency: reduceTransparency))
            .fixedSize(horizontal: controller.partialText.isEmpty, vertical: true)
            .frame(maxWidth: 500)
    }

    @ViewBuilder
    private var content: some View {
        switch controller.hudPhase {
        case .hidden:
            EmptyView()
        case .listening:
            VStack(alignment: .leading, spacing: 10) {
                if !controller.partialText.isEmpty {
                    Text(controller.partialText)
                        .font(.system(size: 15, weight: .medium))
                        .lineLimit(3)
                        .truncationMode(.head)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentTransition(.opacity)
                }
                HStack(spacing: 10) {
                    Circle().fill(.red).frame(width: 8, height: 8)
                    WaveformView(levels: controller.levels)
                    if let start = controller.recordingStarted {
                        TimelineView(.periodic(from: start, by: 1)) { context in
                            Text(Duration.seconds(context.date.timeIntervalSince(start).rounded(.down)),
                                 format: .time(pattern: .minuteSecond))
                                .font(.system(size: 12, weight: .medium).monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 16)
                    Text(controller.mode == .hold ? "Release to insert, Esc to cancel" : "Press again to insert, Esc to cancel")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
        case .transcribing:
            HStack(spacing: 10) {
                ProgressView().controlSize(.small)
                Text("Transcribing").font(.system(size: 14, weight: .semibold))
                Text(controller.engineID.shortName)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
        case .done:
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .symbolEffect(.bounce, value: controller.hudPhase)
                Text("Inserted").font(.system(size: 14, weight: .semibold))
            }
        case .error(let message):
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.white, .red)
                Text(message)
                    .font(.system(size: 13, weight: .medium))
                    .lineLimit(2)
            }
        }
    }
}

/// Liquid Glass normally; a solid capsule when Reduce Transparency is on.
private struct HUDBackground<S: InsettableShape>: ViewModifier {
    let shape: S
    let reduceTransparency: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if reduceTransparency {
            content.background(Color(nsColor: .windowBackgroundColor), in: shape)
                .overlay(shape.strokeBorder(.separator))
        } else {
            content.glassEffect(.regular, in: shape)
        }
    }
}

struct WaveformView: View {
    let levels: [Float]

    var body: some View {
        HStack(alignment: .center, spacing: 2.5) {
            ForEach(levels.indices, id: \.self) { i in
                Capsule()
                    .fill(.primary)
                    .frame(width: 3, height: 4 + CGFloat(levels[i]) * 16)
            }
        }
        .frame(height: 20)
        .animation(.linear(duration: 0.08), value: levels)
    }
}

extension EngineID {
    var shortName: String {
        switch self {
        case .parakeetV3: "Parakeet v3"
        case .nemotronStreaming: "Nemotron"
        case .qwen3ASR: "Qwen3-ASR"
        }
    }
}
