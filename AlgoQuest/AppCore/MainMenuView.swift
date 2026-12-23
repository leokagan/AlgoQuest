import SwiftUI

struct MainMenuView: View {
    let progress: ProgressStore
    @State private var confirmsReset = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                RobotFace(mood: .happy, size: 100).drifting(by: 5, duration: 1.8, vertical: true)
                VStack(spacing: 6) {
                    PixelImage(image: PixelArt.title, height: 52)
                        .accessibilityElement()
                        .accessibilityHidden(false)
                        .accessibilityLabel("ALGO QUEST")
                        .accessibilityAddTraits(.isHeader)
                    Text("Think. Build. Run.")
                        .font(.system(.headline, design: .monospaced, weight: .bold))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 10)
                .pixelPanel(Color(hex: 0x2C3E73))
                NavigationLink(value: AppRoute.map) {
                    Label(progress.stars.isEmpty ? "Play" : "Continue", systemImage: "play.fill")
                        .font(.system(.largeTitle, design: .monospaced, weight: .heavy))
                        .frame(minWidth: 220, minHeight: 44)
                }
                .buttonStyle(PixelButtonStyle(fill: Color(hex: 0xC2410C)))
                .padding(.top, 6)
                HStack(spacing: 14) {
                    if !progress.stars.isEmpty {
                        Label("\(progress.stars.values.reduce(0, +))", systemImage: "star.fill")
                            .foregroundStyle(Color.primary)
                            .accessibilityLabel("\(progress.stars.values.reduce(0, +)) stars")
                        Button("Start over", role: .destructive) { confirmsReset = true }
                            .frame(minHeight: 44)
                    }
                    #if DEBUG
                    NavigationLink("Engine Debug") { EngineDebugView() }
                    #endif
                }
                .font(.footnote.bold())
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color(.systemBackground).opacity(0.9), in: PixelBox(step: 3))
            }
            .multilineTextAlignment(.center)
            .padding()
            .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(.center)
        .scrollBounceBehavior(.basedOnSize)
        .background { PixelBackdrop() }
        .alert("Start over?", isPresented: $confirmsReset) {
            Button("Erase my stars", role: .destructive) { progress.reset() }
            Button("Cancel", role: .cancel) {}
        }
    }
}

#Preview {
    NavigationStack { MainMenuView(progress: ProgressStore()) }
}
