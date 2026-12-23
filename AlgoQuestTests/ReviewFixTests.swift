import Foundation
import SpriteKit
import Testing
@testable import AlgoQuest

@MainActor
struct ReviewFixTests {
    @Test func movingToAMissingPlaceKeepsTheBlock() {
        let a = FlowNode(block: FlowchartBlock(type: .write))
        var document = FlowDocument(nodes: [a])
        let before = document
        document.move(a.id, to: FlowSlot(parent: UUID(), index: 0))
        #expect(document == before)
    }

    @Test(arguments: [
        (1, "Hello", true), (14, "Wake up", true), (11, "Go!", true), (7, "Closed", true),
        (4, "coins", false), (3, "5 +", false), (1, "\"Hi", false)
    ])
    func missingQuoteMarksAreNamed(levelID: Int, text: String, needsQuotes: Bool) throws {
        let level = try #require(LevelCatalog.levels.first { $0.id == levelID })
        let progress = ProgressStore(defaults: try #require(UserDefaults(suiteName: "test-\(UUID().uuidString)")))
        let model = PlayModel(level: level, progress: progress)
        model.edit { $0.nodes = [Solutions.output(text)] }
        model.runImmediately()
        #expect(model.phase == .failed)
        #expect((model.speech == "Text needs quote marks around it.") == needsQuotes, "\(model.speech)")
    }

    @Test func wordsGetTheirQuoteMarks() {
        #expect(BlockEditorView.adding(words: "Hi ", to: "", replaces: false) == "\"Hi \"")
        #expect(BlockEditorView.adding(words: "“sunny”", to: "weather == ", replaces: false) == "weather == \"sunny\"")
        #expect(BlockEditorView.unquotedWords(in: "Hello", variables: []) == "Hello")
        #expect(BlockEditorView.unquotedWords(in: "name", variables: ["name"]) == nil)
        #expect(BlockEditorView.unquotedWords(in: "n + 1", variables: ["n"]) == nil)
    }

    @Test func orReplacesAnd() {
        #expect(BlockEditorView.applying("OR", to: "age < 6 AND age > 60", replaces: false) == "age < 6 OR age > 60")
        #expect(BlockEditorView.applying("AND", to: "a == \"or\"", replaces: false) == "a == \"or\" AND ")
    }

    @Test func sumsStayOnOneLine() {
        #expect("Output 5 + 3, then".keepingSumsTogether == "Output 5\u{00A0}+\u{00A0}3, then")
    }

    @Test func theSceneRestsUntilSomethingHappens() {
        let view = SKView(frame: CGRect(x: 0, y: 0, width: 600, height: 180))
        let scene = PlatformScene(world: .basics, reduceMotion: true)
        view.presentScene(scene)
        for _ in 0..<3 { scene.didFinishUpdate() }
        #expect(view.isPaused)
        scene.handle(.say("Hi"))
        #expect(!view.isPaused)
        for _ in 0..<3 { scene.didFinishUpdate() }
        #expect(!view.isPaused)
    }
}
