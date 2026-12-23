import SwiftUI

struct RootView: View {
    @State private var progress = ProgressStore()
    @State private var path: [AppRoute] = []

    var body: some View {
        NavigationStack(path: $path) {
            MainMenuView(progress: progress)
                .navigationDestination(for: AppRoute.self) { route in
                    switch route {
                    case .map:
                        LevelMapView(progress: progress)
                    case .level(let level):
                        // A new identity for each level, so nothing carries over.
                        PlayView(level: level, progress: progress, path: $path).id(level.id)
                    case .ending:
                        EndingView(progress: progress, path: $path)
                    }
                }
        }
    }
}
