import CoreGraphics
import Testing
@testable import AlgoQuest

struct DragTests {
    private let everywhere = CGRect(x: -1000, y: -1000, width: 4000, height: 4000)

    private func node(_ type: BlockType, inner: [FlowNode] = []) -> FlowNode {
        FlowNode(block: FlowchartBlock(type: type), inner: inner)
    }

    @Test func convertsBetweenScreenAndChart() {
        let origin = CGPoint(x: 150, y: -40)
        let screen = DragLogic.screenPoint(CGPoint(x: 100, y: 200), chartOrigin: origin, scale: 0.5)
        #expect(screen == CGPoint(x: 200, y: 60))
        #expect(DragLogic.chartPoint(screen, chartOrigin: origin, scale: 0.5) == CGPoint(x: 100, y: 200))
    }

    @Test(arguments: [0.5, 1, 1.6] as [CGFloat])
    func snapsToTheNearestSlotAtAnyZoomAndScroll(scale: CGFloat) {
        var document = FlowDocument()
        document.nodes = [node(.write), node(.write)]
        let slots = FlowLayout(document).slots
        let origin = CGPoint(x: -30, y: 70)
        for slot in slots {
            let center = DragLogic.screenPoint(slot.center, chartOrigin: origin, scale: scale)
            let found = DragLogic.nearestSlot(
                to: CGPoint(x: center.x + 10, y: center.y - 8), in: slots,
                chartOrigin: origin, scale: scale, viewport: everywhere
            )
            #expect(found == slot.slot)
        }
    }

    @Test func ignoresFarAndHiddenSlots() throws {
        let slots = FlowLayout(FlowDocument()).slots
        let center = try #require(slots.first?.center)
        let far = CGPoint(x: center.x + DragLogic.snapRadius + 1, y: center.y)
        #expect(DragLogic.nearestSlot(to: far, in: slots, chartOrigin: .zero, scale: 1, viewport: everywhere) == nil)
        let beside = CGRect(x: center.x + 5, y: center.y - 50, width: 100, height: 100)
        let near = CGPoint(x: center.x + 10, y: center.y)
        #expect(DragLogic.nearestSlot(to: near, in: slots, chartOrigin: .zero, scale: 1, viewport: beside) == nil)
    }

    @Test func aBlockCannotBeDroppedInsideItself() {
        let inside = node(.ifBlock)
        let loop = node(.whileLoop, inner: [inside])
        var document = FlowDocument()
        document.nodes = [loop, node(.write)]

        let moving = DragLogic.targets(for: .move(loop.id), in: document)
        #expect(moving.allSatisfy { $0.slot.parent == nil })
        #expect(moving.count == 3)
        #expect(DragLogic.targets(for: .new(.write), in: document).count == FlowLayout(document).slots.count)
        #expect(DragLogic.targets(for: .move(inside.id), in: document).contains { $0.slot.parent == loop.id })
    }

    /// A drop on slot `to` of the same line, moving up and down.
    @Test(arguments: [false, true])
    func reordersWithinOneLine(isNested: Bool) {
        let blocks = [node(.declare), node(.assignment), node(.read), node(.write)]
        let loop = node(.whileLoop, inner: blocks)
        let parent = isNested ? loop.id : nil
        for from in blocks.indices {
            for to in 0...blocks.count {
                var document = FlowDocument()
                document.nodes = isNested ? [loop] : blocks
                document.move(blocks[from].id, to: FlowSlot(parent: parent, index: to))

                // The block lands between the neighbours that were around the slot.
                var expected = blocks.map(\.id)
                expected.insert(expected.remove(at: from), at: to > from ? to - 1 : to)
                let line = isNested ? document.nodes[0].inner : document.nodes
                #expect(line.map(\.id) == expected)
            }
        }
    }

    @Test func lettingGoChoosesAnAction() {
        let id = FlowchartBlock(type: .write).id
        let slot = FlowSlot(parent: nil, index: 0)
        #expect(DragLogic.action(for: .new(.read), target: slot, isOverTrash: false) == .add(.read, slot))
        #expect(DragLogic.action(for: .new(.read), target: nil, isOverTrash: false) == nil)
        #expect(DragLogic.action(for: .move(id), target: slot, isOverTrash: false) == .move(id, slot))
        #expect(DragLogic.action(for: .move(id), target: nil, isOverTrash: true) == .delete(id))
        #expect(DragLogic.action(for: .move(id), target: nil, isOverTrash: false) == nil)
    }

    @Test func scrollsOnlyNearEdges() {
        let viewport = CGRect(x: 0, y: 0, width: 300, height: 300)
        #expect(DragLogic.autoScroll(at: CGPoint(x: 150, y: 150), viewport: viewport) == .zero)
        #expect(DragLogic.autoScroll(at: CGPoint(x: 5, y: 150), viewport: viewport).dx < 0)
        #expect(DragLogic.autoScroll(at: CGPoint(x: 150, y: 295), viewport: viewport).dy > 0)
        #expect(DragLogic.autoScroll(at: CGPoint(x: 400, y: 150), viewport: viewport) == .zero)
    }
}
