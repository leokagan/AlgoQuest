import Foundation
import Testing
@testable import AlgoQuest

struct AlgorithmGraphTests {
    private let graph = AlgorithmGraph.scoreExample

    @Test func sampleHasSevenBlocks() {
        #expect(graph.blocks.count == 7)
    }

    @Test(arguments: [BlockType.start, .end])
    func sampleHasExactlyOne(_ type: BlockType) {
        #expect(graph.blocks.filter { $0.type == type }.count == 1)
    }

    @Test func ifBlockHasOneTrueAndOneFalseConnection() throws {
        let ifBlock = try #require(graph.blocks.first { $0.type == .ifBlock })
        let outgoing = graph.connections.filter { $0.from == ifBlock.id }
        #expect(outgoing.count == 2)
        #expect(outgoing.filter { $0.kind == .ifTrue }.count == 1)
        #expect(outgoing.filter { $0.kind == .ifFalse }.count == 1)
    }

    @Test func nextBlockFollowsConnectionKind() throws {
        let ifBlock = try #require(graph.blocks.first { $0.type == .ifBlock })
        let win = try #require(graph.nextBlock(after: ifBlock.id, via: .ifTrue))
        let retry = try #require(graph.nextBlock(after: ifBlock.id, via: .ifFalse))
        #expect(win.expression == "\"You win!\"")
        #expect(retry.expression == "\"Try again!\"")
        #expect(graph.nextBlock(after: win.id)?.type == .end)
        #expect(graph.nextBlock(after: retry.id)?.type == .end)
        #expect(graph.nextBlock(after: ifBlock.id, via: .normal) == nil)
    }

    @Test func graphSurvivesCodableRoundTrip() throws {
        let data = try JSONEncoder().encode(graph)
        #expect(try JSONDecoder().decode(AlgorithmGraph.self, from: data) == graph)
    }
}
