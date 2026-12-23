import SwiftUI

struct EndingView: View {
    let progress: ProgressStore
    @Binding var path: [AppRoute]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                RobotFace(mood: .happy, size: 100)
                Text("You did it!").font(.system(.largeTitle, design: .monospaced, weight: .heavy))
                Text("You opened the Star Castle. You can build real algorithms with variables, decisions and loops!")
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 460)
                Label("\(progress.stars.values.reduce(0, +)) of \(LevelCatalog.levels.count * 3) stars", systemImage: "star.fill")
                    .font(.title3.bold())
                    .foregroundStyle(Color.accentColor)
                Button("Back to the map") { path = [.map] }
                    .buttonStyle(PixelButtonStyle())
            }
            .padding(24)
            .pixelPanel(Color(.systemBackground))
            .padding()
            .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(.center)
        .background { PixelBackdrop(world: .final) }
        .navigationBarBackButtonHidden()
    }
}
