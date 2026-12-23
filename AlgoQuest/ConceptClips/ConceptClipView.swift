import SwiftUI

/// Plays one concept clip. It can always be closed.
struct ConceptClipView: View {
    let world: World
    private let clip: ConceptClip
    private let frames: [ClipFrame]

    @State private var index = 0
    /// Goes from 0 to 1 after each step, in 30 fps ticks.
    @State private var progress = 1.0
    @State private var voice = RobotVoice()
    @AppStorage(RobotVoice.enabledKey) private var isVoiceOn = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dismiss) private var dismiss

    init(concept: Concept, world: World) {
        self.world = world
        clip = .clip(for: concept)
        frames = (try? clip.run().frames) ?? []
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(clip.title)
                    .font(.system(.title3, design: .monospaced, weight: .heavy))
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Close", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly)
                    .buttonStyle(BarButtonStyle())
            }
            if frames.indices.contains(index) {
                ConceptStage(clip: clip, frame: frames[index], progress: progress)
                    .background(Color(hex: WorldTheme(world).sky))
                    .accessibilityHidden(true)
                Text(frames[index].sentence)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("clip-sentence")
            }
            HStack {
                if index < frames.count - 1 {
                    Button("Next step") { index += 1 }
                } else {
                    Button("Again") { index = 0 }
                    Button("Got it") { dismiss() }
                }
            }
            .buttonStyle(BarButtonStyle(fill: Color(.secondarySystemBackground)))
        }
        .padding(12)
        .task(id: "\(index)-\(scenePhase == .active)") { await play() }
        .onDisappear { voice.stop() }
    }

    private func play() async {
        guard scenePhase == .active, frames.indices.contains(index) else {
            voice.stop()
            return
        }
        let frame = frames[index]
        if voiceOver {
            AccessibilityNotification.Announcement(frame.sentence).post()
        } else if isVoiceOn {
            voice.speak(frame.sentence)
        }
        let started = ContinuousClock.now
        if !reduceMotion {
            for tick in 0...9 {
                progress = Double(tick) / 9
                try? await Task.sleep(for: .seconds(1.0 / 30))
                if Task.isCancelled { return }
            }
        }
        progress = 1
        // With Reduce Motion or VoiceOver the child moves through the stills.
        guard !reduceMotion, !voiceOver, index < frames.count - 1 else { return }
        try? await Task.sleep(until: started + .seconds(frame.seconds), clock: .continuous)
        if !Task.isCancelled { index += 1 }
    }
}

#Preview {
    ConceptClipView(concept: .ifPath, world: .decisions)
}
