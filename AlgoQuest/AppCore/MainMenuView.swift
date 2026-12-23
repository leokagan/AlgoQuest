import SwiftUI

struct MainMenuView: View {
    let progress: ProgressStore
    @State private var confirmsReset = false

    var body: some View {
        GeometryReader { area in
            let width = area.size.width, height = area.size.height
            HStack(spacing: width * 0.04) {
                RobotFace(mood: .happy, size: min(height * 0.74, width * 0.4))
                    .drifting(by: 6, duration: 1.8, vertical: true)
                VStack(spacing: height * 0.06) {
                    title(width: width, height: height)
                    NavigationLink(value: AppRoute.map) {
                        Label(progress.stars.isEmpty ? "Play" : "Continue", systemImage: "play.fill")
                            .font(.system(size: min(height * 0.12, width * 0.062), weight: .heavy, design: .monospaced))
                            .lineLimit(1)
                            .frame(minWidth: width * 0.42, minHeight: height * 0.19)
                    }
                    .buttonStyle(PixelButtonStyle(fill: Color(hex: 0xC2410C)))
                }
            }
            .frame(width: width, height: height)
        }
        .overlay(alignment: .bottomLeading) { startOver }
        .overlay(alignment: .topTrailing) { MusicToggle().padding(8) }
        .background { PixelBackdrop() }
        .toolbar(.hidden, for: .navigationBar)
        .alert("Start over?", isPresented: $confirmsReset) {
            Button("Erase my stars", role: .destructive) {
                progress.reset()
                SeenIntros().clear()
                SeenConcepts().clear()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func title(width: CGFloat, height: CGFloat) -> some View {
        VStack(spacing: 8) {
            PixelImage(image: PixelArt.title, height: min(height * 0.2, width * 0.068))
                .accessibilityElement()
                .accessibilityHidden(false)
                .accessibilityLabel("ALGO QUEST")
                .accessibilityAddTraits(.isHeader)
            Text("Think. Build. Run.")
                .font(.system(size: min(height * 0.065, width * 0.033), weight: .bold, design: .monospaced))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .pixelPanel(Color(hex: 0x2C3E73))
    }

    @ViewBuilder
    private var startOver: some View {
        if !progress.stars.isEmpty {
            Button("Start over", role: .destructive) { confirmsReset = true }
                .font(.footnote.bold())
                .padding(.horizontal, 10)
                .frame(minHeight: 44)
                .background(Color(.systemBackground).opacity(0.9), in: PixelBox(step: 3))
                .padding(4)
        }
    }

}

#Preview {
    NavigationStack { MainMenuView(progress: ProgressStore()) }
}
