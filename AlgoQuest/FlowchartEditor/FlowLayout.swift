import CoreGraphics
import Foundation

/// Positions for every shape and arrow, arranged the way Flowgorithm draws them:
/// If has False on the left and True on the right; loop bodies hang on the right and return.
struct FlowLayout {
    struct Shape: Identifiable {
        let block: FlowchartBlock
        let frame: CGRect
        var id: UUID { block.id }
    }
    struct Line {
        let points: [CGPoint]
        var hasArrow = true
    }
    struct Label: Identifiable {
        let id: String
        let text: String
        let center: CGPoint
    }
    struct Slot: Identifiable {
        let slot: FlowSlot
        let center: CGPoint
        var id: FlowSlot { slot }
    }

    private(set) var shapes: [Shape] = []
    private(set) var lines: [Line] = []
    private(set) var labels: [Label] = []
    private(set) var slots: [Slot] = []
    private(set) var joins: [CGPoint] = []
    private(set) var size: CGSize = .zero

    private typealias Extent = (left: CGFloat, right: CGFloat)
    private static let gap: CGFloat = 50
    private static let margin: CGFloat = 24

    init(_ document: FlowDocument) {
        let terminal = Self.size(of: document.start)
        let extent = Self.extent(of: document.nodes)
        let left = max(extent.left, terminal.width / 2)
        let x = left + Self.margin

        var y = Self.margin
        place(document.start, x: x, y: y)
        y = line(document.nodes, parent: nil, branch: .inner, x: x, y: y + terminal.height, endsWithArrow: true)
        place(document.end, x: x, y: y)
        size = CGSize(
            width: x + max(extent.right, terminal.width / 2) + Self.margin,
            height: y + terminal.height + Self.margin
        )
    }

    // MARK: Measuring

    private static func size(of block: FlowchartBlock) -> CGSize {
        let text = CGFloat(min(block.label.count, 26)) * 9
        switch block.type {
        case .start, .end: return CGSize(width: 130, height: 44)
        case .declare: return CGSize(width: max(130, text + 48), height: 58)
        case .assignment: return CGSize(width: max(130, text + 32), height: 48)
        case .read, .write: return CGSize(width: max(140, text + 64), height: 48)
        case .ifBlock: return CGSize(width: max(150, text * 1.4 + 60), height: 84)
        case .forLoop, .whileLoop: return CGSize(width: max(150, text + 64), height: 52)
        }
    }

    private static func extent(of nodes: [FlowNode]) -> Extent {
        nodes.reduce((36, 36)) { result, node in
            let own = extent(of: node)
            return (max(result.left, own.left), max(result.right, own.right))
        }
    }

    private static func extent(of node: FlowNode) -> Extent {
        let half = size(of: node.block).width / 2
        switch node.block.type {
        case .ifBlock:
            return (
                branchOffset(half, extent(of: node.otherwise).right) + extent(of: node.otherwise).left,
                branchOffset(half, extent(of: node.inner).left) + extent(of: node.inner).right
            )
        case .forLoop, .whileLoop:
            let body = extent(of: node.inner)
            return (max(half, 60), loopOffset(half, body.left) + body.right)
        default:
            return (half, half)
        }
    }

    private static func branchOffset(_ half: CGFloat, _ facing: CGFloat) -> CGFloat {
        max(half + 24, facing + 16)
    }

    private static func loopOffset(_ half: CGFloat, _ facing: CGFloat) -> CGFloat {
        max(half + 28, half / 2 + facing + 18)
    }

    // MARK: Placing

    private mutating func place(_ block: FlowchartBlock, x: CGFloat, y: CGFloat) {
        let size = Self.size(of: block)
        shapes.append(Shape(
            block: block,
            frame: CGRect(x: x - size.width / 2, y: y, width: size.width, height: size.height)
        ))
    }

    /// Places blocks downwards from `y`, with a slot on every arrow. Returns the new bottom.
    private mutating func line(
        _ nodes: [FlowNode], parent: UUID?, branch: FlowSlot.Branch,
        x: CGFloat, y: CGFloat, endsWithArrow: Bool
    ) -> CGFloat {
        var y = y
        for index in 0...nodes.count {
            let next = y + Self.gap
            slots.append(Slot(
                slot: FlowSlot(parent: parent, branch: branch, index: index),
                center: CGPoint(x: x, y: y + Self.gap / 2 - 3)
            ))
            lines.append(Line(
                points: [CGPoint(x: x, y: y), CGPoint(x: x, y: next)],
                hasArrow: index < nodes.count || endsWithArrow
            ))
            y = index < nodes.count ? place(nodes[index], x: x, y: next) : next
        }
        return y
    }

    private mutating func place(_ node: FlowNode, x: CGFloat, y: CGFloat) -> CGFloat {
        place(node.block, x: x, y: y)
        let size = Self.size(of: node.block)
        let half = size.width / 2
        let middle = y + size.height / 2
        let bottom = y + size.height

        switch node.block.type {
        case .ifBlock:
            let falseX = x - Self.branchOffset(half, Self.extent(of: node.otherwise).right)
            let trueX = x + Self.branchOffset(half, Self.extent(of: node.inner).left)
            label("False", node, CGPoint(x: x - half - 6, y: middle - 16))
            label("True", node, CGPoint(x: x + half + 6, y: middle - 16))
            corner(from: CGPoint(x: x - half, y: middle), to: CGPoint(x: falseX, y: bottom))
            corner(from: CGPoint(x: x + half, y: middle), to: CGPoint(x: trueX, y: bottom))

            let falseEnd = line(node.otherwise, parent: node.id, branch: .otherwise, x: falseX, y: bottom, endsWithArrow: false)
            let trueEnd = line(node.inner, parent: node.id, branch: .inner, x: trueX, y: bottom, endsWithArrow: false)
            let join = CGPoint(x: x, y: max(falseEnd, trueEnd) + 10)
            for (startX, startY, edge) in [(falseX, falseEnd, CGFloat(-9)), (trueX, trueEnd, 9)] {
                lines.append(Line(points: [
                    CGPoint(x: startX, y: startY), CGPoint(x: startX, y: join.y), CGPoint(x: x + edge, y: join.y)
                ]))
            }
            joins.append(join)
            return join.y + 9

        case .forLoop, .whileLoop:
            let isFor = node.block.type == .forLoop
            let bodyX = x + Self.loopOffset(half, Self.extent(of: node.inner).left)
            label(isFor ? "Next" : "True", node, CGPoint(x: x + half + 14, y: middle - 14))
            label(isFor ? "Done" : "False", node, CGPoint(x: x - 28, y: bottom + 12))
            corner(from: CGPoint(x: x + half, y: middle), to: CGPoint(x: bodyX, y: bottom))

            let bodyEnd = line(node.inner, parent: node.id, branch: .inner, x: bodyX, y: bottom, endsWithArrow: false)
            let returnX = x + half / 2
            lines.append(Line(points: [
                CGPoint(x: bodyX, y: bodyEnd), CGPoint(x: bodyX, y: bodyEnd + 8),
                CGPoint(x: returnX, y: bodyEnd + 8), CGPoint(x: returnX, y: bottom)
            ]))
            lines.append(Line(points: [CGPoint(x: x, y: bottom), CGPoint(x: x, y: bodyEnd + 16)], hasArrow: false))
            return bodyEnd + 16

        default:
            return bottom
        }
    }

    private mutating func corner(from start: CGPoint, to end: CGPoint) {
        lines.append(Line(points: [start, CGPoint(x: end.x, y: start.y), end], hasArrow: false))
    }

    private mutating func label(_ text: String, _ node: FlowNode, _ center: CGPoint) {
        labels.append(Label(id: "\(node.id)-\(text)", text: text, center: center))
    }
}
