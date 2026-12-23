import SwiftUI

struct MainMenuView: View {
    let progress: ProgressStore
    @State private var confirmsReset = false

    var body: some View {
        VStack(spacing: 12) {
            RobotFace(mood: .happy, size: 96)
            PixelImage(image: PixelArt.title, height: 64)
                .accessibilityElement()
                .accessibilityHidden(false)
                .accessibilityLabel("ALGO QUEST")
                .accessibilityAddTraits(.isHeader)
            Text("Think. Build. Run.")
                .font(.system(.title2, design: .monospaced, weight: .bold))
                .foregroundStyle(Color(hex: PixelArt.ink))
            NavigationLink(value: AppRoute.map) {
                Text(progress.stars.isEmpty ? "Play" : "Continue")
                    .frame(minWidth: 160)
            }
            .buttonStyle(PixelButtonStyle())
            HStack {
                if !progress.stars.isEmpty {
                    Button("Start over", role: .destructive) { confirmsReset = true }
                }
                #if DEBUG
                NavigationLink("Engine Debug") { EngineDebugView() }
                #endif
            }
            .font(.footnote.bold())
            .padding(8)
            .background(.white.opacity(0.85), in: PixelBox(step: 3))
        }
        .multilineTextAlignment(.center)
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { PixelBackdrop() }
        .alert("Start over?", isPresented: $confirmsReset) {
            Button("Erase my stars", role: .destructive) {
                progress.reset()
                SeenIntros().clear()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

#Preview {
    NavigationStack { MainMenuView(progress: ProgressStore()) }
}
