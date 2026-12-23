import SwiftUI

extension View {
    /// Slowly moves back and forth a few times, then rests to save power. Stays still with Reduce Motion.
    func drifting(by distance: CGFloat, duration: Double, vertical: Bool = false) -> some View {
        modifier(Drift(distance: distance, duration: duration, vertical: vertical))
    }

    /// Bolt hops once when he has something to say, or tilts his head kindly after a mistake.
    func reacting(to speech: String, mood: PixelArt.Face) -> some View {
        modifier(Reaction(speech: speech, mood: mood))
    }
}

private struct Drift: ViewModifier {
    let distance: CGFloat
    let duration: Double
    let vertical: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var moved = false

    func body(content: Content) -> some View {
        content
            .offset(x: !vertical && moved ? distance : 0, y: vertical && moved ? -distance : 0)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: duration).repeatCount(5, autoreverses: true)) { moved = true }
            }
    }
}

private struct Reaction: ViewModifier {
    let speech: String
    let mood: PixelArt.Face
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            content.phaseAnimator([false, true, false], trigger: speech) { view, active in
                view
                    .offset(y: active && mood != .puzzled ? -8 : 0)
                    .rotationEffect(.degrees(active && mood == .puzzled ? 10 : 0))
            } animation: { _ in
                .spring(duration: 0.25, bounce: 0.5)
            }
        }
    }
}

/// Coloured squares that fall once. Nothing is drawn with Reduce Motion.
struct Confetti: View {
    var delay = 0.0
    @State private var falls = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { area in
            if !reduceMotion {
                ForEach(0..<30, id: \.self) { index in
                    Rectangle()
                        .fill(Color(hex: [0xFFD23F, 0xF0524F, 0x7CFFB2, 0x5AB0FF, 0xF4F4F4][index % 5]))
                        .frame(width: 8, height: index.isMultiple(of: 2) ? 8 : 12)
                        .rotationEffect(.degrees(falls ? Double(index * 47) : 0))
                        .position(
                            x: area.size.width * CGFloat((index * 41) % 97) / 97,
                            y: falls ? area.size.height + 20 : -20 - CGFloat(index % 7) * 18
                        )
                        .animation(.easeIn(duration: 1.6 + Double(index % 6) * 0.25).delay(delay), value: falls)
                }
            }
        }
        .onAppear { falls = true }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
