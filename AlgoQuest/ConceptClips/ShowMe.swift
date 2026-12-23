import SwiftUI

extension View {
    /// Presents the level's clip, by itself the first time its concept comes up.
    func conceptClip(for level: Level, isPresented: Binding<Bool>) -> some View {
        modifier(ShowMe(level: level, isPresented: isPresented))
    }
}

private struct ShowMe: ViewModifier {
    let level: Level
    @Binding var isPresented: Bool

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $isPresented) {
                if let concept = ConceptMap.byLevel[level.id] {
                    ConceptClipView(concept: concept, world: level.world)
                }
            }
            .task {
                guard let concept = ConceptMap.byLevel[level.id], !SeenConcepts().contains(concept) else { return }
                // A sheet asked for while the screen is still sliding in can be lost.
                try? await Task.sleep(for: .seconds(0.6))
                if Task.isCancelled { return }
                SeenConcepts().insert(concept)
                isPresented = true
            }
    }
}
