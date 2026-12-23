import SwiftUI

/// The whole screen celebrates a solved level. The way forward is the biggest button.
struct WinView: View {
    let world: World
    let stars: Int
    /// The story of this level.
    let line: String
    /// Set when this level gave a piece of the star.
    let pieces: Int?
    let nextTitle: String
    let onMap: () -> Void
    let onNext: () -> Void

    var body: some View {
        GeometryReader { area in
            let height = area.size.height
            // The buttons stay outside the scrolling part, so they are always in sight.
            VStack(spacing: height * 0.02) {
                GeometryReader { space in
                    ScrollView {
                        story(height: height).frame(maxWidth: .infinity, minHeight: space.size.height)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
                HStack(spacing: 20) {
                    Button("Map", action: onMap)
                        .buttonStyle(PixelButtonStyle(fill: Color(.systemGray5), text: .primary))
                    Button(action: onNext) {
                        Label(nextTitle, systemImage: "play.fill")
                            .font(.system(.title, design: .monospaced, weight: .heavy))
                            .frame(minWidth: area.size.width * 0.28, minHeight: 44)
                    }
                    .buttonStyle(PixelButtonStyle(fill: Color(hex: 0xC2410C)))
                }
                .padding(.bottom, 8)
            }
            .frame(maxWidth: .infinity)
        }
        .background { PixelBackdrop(world: world) }
        .overlay { Confetti(delay: 1.2).ignoresSafeArea() }
        // VoiceOver must not reach the game behind this screen.
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    private func story(height: CGFloat) -> some View {
        VStack(spacing: height * 0.02) {
            if let pieces {
                StarPiecesView(count: pieces, size: min(height * 0.11, 80))
            } else {
                RobotFace(mood: .happy, size: height * 0.26)
            }
            VStack(spacing: 6) {
                Text("Great job!")
                    .font(.system(size: height * 0.08, weight: .heavy, design: .monospaced))
                StarsView(count: stars, font: .system(size: height * 0.09), popDelay: 1.4)
                Text(line)
                    .font(.system(.headline, design: .rounded))
                if pieces != nil {
                    Text(PlayModel.pieceLine).font(.system(.title3, design: .monospaced, weight: .heavy))
                    Text(PlayModel.restLine).font(.system(.subheadline, design: .rounded))
                }
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 8)
            .frame(maxWidth: 620)
            .pixelPanel(Color(hex: 0x2C3E73))
        }
        .padding(.top, 8)
        .padding(.horizontal, 8)
    }
}

/// The four places for the star. The newest piece flies into its place once.
private struct StarPiecesView: View {
    let count: Int
    let size: CGFloat
    @State private var arrived = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 10) {
            ForEach(1...4, id: \.self) { index in
                let isNew = index == count && !reduceMotion && !arrived
                ZStack {
                    PixelImage(image: PixelArt.star, height: size).grayscale(1).opacity(0.3)
                    if index <= count {
                        PixelImage(image: PixelArt.star, height: size)
                            .offset(y: isNew ? -size * 3 : 0)
                            .scaleEffect(isNew ? 2 : 1)
                            .opacity(isNew ? 0 : 1)
                    }
                }
            }
        }
        .onAppear {
            // After the robot has reached the door and this screen has faded in.
            withAnimation(.spring(duration: 0.8, bounce: 0.4).delay(1.8)) { arrived = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) of 4 star pieces")
    }
}
