import CoreGraphics

/// Which intro scene is on screen, and which drags are done.
struct IntroPager {
    enum Swipe {
        case forward, back
    }

    let scenes: [IntroScene]
    private(set) var index = 0
    private var solved: Set<Int> = []

    init(world: World) {
        scenes = IntroScript.scenes(for: world)
    }

    var scene: IntroScene { scenes[index] }
    var isLast: Bool { index == scenes.count - 1 }
    var isSolved: Bool { solved.contains(index) }

    /// Returns `false` when there is no next scene, so the intro is over.
    mutating func forward() -> Bool {
        guard !isLast else { return false }
        index += 1
        return true
    }

    mutating func back() {
        index = max(index - 1, 0)
    }

    /// Returns `true` if the drop was right. A drag is never needed to move on.
    mutating func drop(at point: CGPoint) -> Bool {
        guard let drag = scene.drag, drag.accepts(point) else { return false }
        solved.insert(index)
        return true
    }

    /// Dragging the page to the left goes on, like turning a page.
    static func swipe(for translation: CGSize) -> Swipe? {
        guard abs(translation.width) >= 60, abs(translation.width) > abs(translation.height) else { return nil }
        return translation.width < 0 ? .forward : .back
    }
}
