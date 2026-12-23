import SwiftUI

/// The whole screen celebrates a solved level. The way forward is the biggest button.
struct WinView: View {
    let world: World
    let stars: Int
    let nextTitle: String
    let onMap: () -> Void
    let onNext: () -> Void

    var body: some View {
        GeometryReader { area in
            let height = area.size.height
            ScrollView {
                VStack(spacing: height * 0.03) {
                    RobotFace(mood: .happy, size: height * 0.3)
                    VStack(spacing: 6) {
                        Text("Great job!")
                            .font(.system(size: height * 0.1, weight: .heavy, design: .monospaced))
                            .foregroundStyle(.white)
                        StarsView(count: stars, font: .system(size: height * 0.12), popDelay: 1.4)
                    }
                    .padding(.horizontal, 32)
                    .padding(.vertical, 10)
                    .pixelPanel(Color(hex: 0x2C3E73))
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
                }
                .frame(maxWidth: .infinity, minHeight: height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background { PixelBackdrop(world: world) }
        .overlay { Confetti(delay: 1.2).ignoresSafeArea() }
        // VoiceOver must not reach the game behind this screen.
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }
}
