import SwiftUI

struct RootView: View {
    @State private var progress = ProgressStore()
    @State private var path: [AppRoute] = []

    var body: some View {
        NavigationStack(path: $path) {
            MainMenuView(progress: progress)
                .overlay(alignment: .topTrailing) { MusicToggle() }
                .navigationDestination(for: AppRoute.self) { route in
                    switch route {
                    case .map:
                        LevelMapView(progress: progress)
                    case .level(let level):
                        // A new identity for each level, so nothing carries over.
                        LevelScreen(level: level, progress: progress, path: $path).id(level.id)
                    case .intro(let world):
                        UnitIntroView(world: world) { _ = path.popLast() }
                    case .ending:
                        EndingView(progress: progress, path: $path)
                    }
                }
        }
        .onChange(of: path, initial: true) { MusicPlayer.shared.play(MusicTrack(path: path)) }
    }
}
