import CoreGraphics
import Foundation
import Testing
@testable import AlgoQuest

struct UnitIntroTests {
    @Test(arguments: World.allCases)
    func everyWorldHasAShortScriptWithOneDrag(_ world: World) {
        let scenes = IntroScript.scenes(for: world)
        #expect((3...4).contains(scenes.count))
        #expect(scenes.compactMap(\.drag).count == 1)
        for scene in scenes {
            let sentences = scene.text.split { ".?!".contains($0) }
            #expect(sentences.allSatisfy { $0.split(separator: " ").count <= 10 }, "\(scene.text)")
        }
    }

    @Test(arguments: World.allCases)
    func dragStartsOnTheCanvasAwayFromItsTarget(_ world: World) throws {
        let drag = try #require(IntroScript.scenes(for: world).compactMap(\.drag).first)
        let canvas = CGRect(origin: .zero, size: IntroScript.canvas)
        #expect(canvas.contains(drag.home))
        #expect(canvas.contains(drag.target))
        #expect(!drag.accepts(drag.home))
        #expect(drag.accepts(drag.target))
    }

    @Test func pagingStopsAtBothEnds() {
        var pager = IntroPager(world: .decisions)
        pager.back()
        #expect(pager.index == 0)
        while !pager.isLast { _ = pager.forward() }
        let movedPastEnd = pager.forward()
        #expect(!movedPastEnd)
        #expect(pager.index == pager.scenes.count - 1)
    }

    @Test func onlyARightDropSolvesAScene() throws {
        var pager = IntroPager(world: .decisions)
        let moved = pager.forward()
        #expect(moved)
        let drag = try #require(pager.scene.drag)
        let wrong = pager.drop(at: CGPoint(x: 70, y: 158))
        #expect(!wrong)
        #expect(!pager.isSolved)
        let right = pager.drop(at: drag.target)
        #expect(right)
        #expect(pager.isSolved)
    }

    @Test func swipesNeedToBeLongAndSideways() {
        #expect(IntroPager.swipe(for: CGSize(width: -120, height: 10)) == .forward)
        #expect(IntroPager.swipe(for: CGSize(width: 120, height: 10)) == .back)
        #expect(IntroPager.swipe(for: CGSize(width: -30, height: 0)) == nil)
        #expect(IntroPager.swipe(for: CGSize(width: -80, height: 200)) == nil)
    }

    @Test func seenIntrosAreRememberedUntilCleared() throws {
        let name = "UnitIntroTests"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let seen = SeenIntros(defaults: defaults)
        seen.clear()
        #expect(!seen.contains(.loops))
        seen.insert(.loops)
        #expect(SeenIntros(defaults: defaults).contains(.loops))
        #expect(!seen.contains(.basics))
        seen.clear()
        #expect(!seen.contains(.loops))
    }
}
