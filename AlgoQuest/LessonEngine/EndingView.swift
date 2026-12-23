import SwiftUI

struct EndingView: View {
    let progress: ProgressStore
    @Binding var path: [AppRoute]

    var body: some View {
        GeometryReader { area in
            let width = area.size.width, height = area.size.height
            HStack(spacing: width * 0.03) {
                HStack(alignment: .bottom, spacing: 12) {
                    RobotFace(mood: .happy, size: min(height * 0.62, width * 0.25))
                        .drifting(by: 6, duration: 1, vertical: true)
                    PixelImage(image: PixelArt.door(isOpen: true), height: min(height * 0.55, width * 0.22))
                }
                ScrollView {
                    message.frame(maxWidth: .infinity, minHeight: height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .padding(.horizontal, 8)
        }
        .background { PixelBackdrop(world: .final) }
        .overlay { Confetti().ignoresSafeArea() }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
    }

    private var message: some View {
        VStack(spacing: 14) {
            VStack(spacing: 10) {
                LitStar()
                Text("You did it!").font(.system(.largeTitle, design: .monospaced, weight: .heavy))
                    .accessibilityAddTraits(.isHeader)
                Text("You opened the Star Castle. You can build real algorithms with variables, decisions and loops!")
                    .font(.title3.bold())
                Label("\(progress.stars.values.reduce(0, +)) of \(LevelCatalog.levels.count * 3) stars", systemImage: "star.fill")
                    .font(.title2.bold())
                    .foregroundStyle(Color(hex: 0xFFD23F))
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(.white)
            .padding(20)
            .frame(maxWidth: 620)
            .pixelPanel(Color(hex: 0x2C3E73))
            Button("Back to the map") { path = [.map] }
                .buttonStyle(PixelButtonStyle(fill: Color(hex: 0xC2410C)))
        }
        .padding(.vertical, 8)
    }
}

/// The star on the castle, dark at first and then shining.
private struct LitStar: View {
    @State private var isLit = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shines = isLit || reduceMotion
        PixelImage(image: PixelArt.star, height: 56)
            .grayscale(shines ? 0 : 1)
            .opacity(shines ? 1 : 0.35)
            .scaleEffect(shines ? 1 : 0.7)
            .shadow(color: Color(hex: 0xFFD23F).opacity(shines ? 0.9 : 0), radius: 16)
            .onAppear {
                withAnimation(.spring(duration: 1, bounce: 0.5).delay(0.8)) { isLit = true }
            }
    }
}
