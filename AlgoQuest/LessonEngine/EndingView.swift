import SwiftUI

struct EndingView: View {
    let progress: ProgressStore
    @Binding var path: [AppRoute]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack(alignment: .bottom, spacing: 18) {
                    RobotFace(mood: .happy, size: 100).drifting(by: 6, duration: 1, vertical: true)
                    PixelImage(image: PixelArt.door(isOpen: true), height: 92)
                }
                Text("You did it!").font(.system(.largeTitle, design: .monospaced, weight: .heavy))
                    .accessibilityAddTraits(.isHeader)
                Text("You opened the Star Castle. You can build real algorithms with variables, decisions and loops!")
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 460)
                Label("\(progress.stars.values.reduce(0, +)) of \(LevelCatalog.levels.count * 3) stars", systemImage: "star.fill")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color(hex: WorldTheme(.final).accent), in: PixelBox(step: 3))
                Button("Back to the map") { path = [.map] }
                    .buttonStyle(PixelButtonStyle(fill: Color(hex: 0xC2410C)))
            }
            .padding(24)
            .pixelPanel(Color(.systemBackground))
            .padding()
            .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(.center)
        .background { PixelBackdrop(world: .final) }
        .overlay { Confetti().ignoresSafeArea() }
        .navigationBarBackButtonHidden()
    }
}
