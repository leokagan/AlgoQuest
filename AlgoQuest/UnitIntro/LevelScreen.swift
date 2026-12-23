import SwiftUI

/// A level, with its world's intro first if the child has not seen it.
struct LevelScreen: View {
    let level: Level
    let progress: ProgressStore
    @Binding var path: [AppRoute]
    @State private var showsIntro: Bool

    init(level: Level, progress: ProgressStore, path: Binding<[AppRoute]>) {
        self.level = level
        self.progress = progress
        _path = path
        _showsIntro = State(initialValue: !SeenIntros().contains(level.world))
    }

    var body: some View {
        if showsIntro {
            UnitIntroView(world: level.world) {
                if let concept = ConceptMap.byLevel[level.id], ConceptMap.introCovers(concept, in: level.world) {
                    SeenConcepts().insert(concept)
                }
                withAnimation { showsIntro = false }
            }
                .transition(.opacity)
        } else {
            PlayView(level: level, progress: progress, path: $path)
        }
    }
}
