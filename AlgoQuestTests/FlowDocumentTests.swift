import CoreGraphics
import Foundation
import Testing
@testable import AlgoQuest

struct FlowDocumentTests {
    private func node(_ type: BlockType) -> FlowNode { FlowNode(block: FlowchartBlock(type: type)) }

    @Test func emptyDocumentIsValid() throws {
        try FlowDocument().graph.validate()
    }

    @Test func nestedDocumentMakesValidGraph() throws {
        var branch = node(.ifBlock)
        branch.inner = [node(.write)]
        var inner = node(.whileLoop)
        inner.inner = [branch]
        var outer = node(.forLoop)
        outer.inner = [node(.write), inner]
        let document = FlowDocument(nodes: [node(.declare), outer])
        try document.graph.validate()
        #expect(document.graph.blocks.count == 8)
    }

    @Test func emptyLoopIsReported() {
        let loop = node(.forLoop)
        #expect(throws: GraphValidationError.missingConnection(blockID: loop.id, kind: .loopBody)) {
            try FlowDocument(nodes: [loop]).graph.validate()
        }
    }

    @Test func moveKeepsOrderAndNeverEntersItself() {
        let a = node(.declare), b = node(.whileLoop), c = node(.write)
        var document = FlowDocument(nodes: [a, b, c])
        document.move(a.id, to: FlowSlot(index: 2))
        #expect(document.nodes.map(\.id) == [b.id, a.id, c.id])
        document.move(c.id, to: FlowSlot(parent: b.id, index: 0))
        #expect(document.node(b.id)?.inner.map(\.id) == [c.id])
        let before = document
        document.move(b.id, to: FlowSlot(parent: b.id, index: 1))
        #expect(document == before)
    }

    @Test func layoutNeverOverlapsShapes() {
        func makeBranch() -> FlowNode {
            var branch = node(.ifBlock)
            branch.inner = [node(.write), node(.ifBlock)]
            branch.otherwise = [node(.forLoop)]
            return branch
        }
        var loop = node(.whileLoop)
        loop.inner = [makeBranch(), node(.assignment)]
        let layout = FlowLayout(FlowDocument(nodes: [loop, makeBranch(), node(.read)]))
        let bounds = CGRect(origin: .zero, size: layout.size)
        for (index, shape) in layout.shapes.enumerated() {
            #expect(bounds.contains(shape.frame))
            for other in layout.shapes[(index + 1)...] { #expect(!shape.frame.intersects(other.frame)) }
        }
        #expect(Set(layout.slots.map(\.slot)).count == layout.slots.count)
    }
}
