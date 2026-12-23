import SpriteKit
import Testing
@testable import AlgoQuest

@MainActor
struct SpeechBubbleTests {
    /// Bolt starts close to the left edge, where a long bubble used to be cut off.
    @Test(arguments: ["snack = 0", "A much longer thing to say"])
    func stayOnScreen(text: String) throws {
        let scene = PlatformScene(world: .loops, reduceMotion: true)
        scene.size = CGSize(width: 270, height: 150)
        scene.handle(.say(text))
        let bubble = try #require(scene.childNode(withName: "//bubble"))
        let parent = try #require(bubble.parent)
        let center = scene.convert(bubble.position, from: parent)
        #expect(center.x - bubble.frame.width / 2 >= 0)
    }
}
