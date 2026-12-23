import CoreGraphics
import Foundation

/// What is being dragged.
enum BlockDrag: Equatable {
    case new(BlockType)
    case move(UUID)
}

/// What letting go does.
enum DropAction: Equatable {
    case add(BlockType, FlowSlot)
    case move(UUID, FlowSlot)
    case delete(UUID)
}

/// The maths of dragging. "Screen" points are global; "chart" points are unscaled flowchart points.
enum DragLogic {
    static let snapRadius: CGFloat = 70

    static func screenPoint(_ point: CGPoint, chartOrigin: CGPoint, scale: CGFloat) -> CGPoint {
        CGPoint(x: chartOrigin.x + point.x * scale, y: chartOrigin.y + point.y * scale)
    }

    static func chartPoint(_ point: CGPoint, chartOrigin: CGPoint, scale: CGFloat) -> CGPoint {
        CGPoint(x: (point.x - chartOrigin.x) / scale, y: (point.y - chartOrigin.y) / scale)
    }

    /// A block cannot be dropped inside itself.
    static func targets(for drag: BlockDrag, in document: FlowDocument) -> [FlowLayout.Slot] {
        let slots = FlowLayout(document).slots
        guard case .move(let id) = drag, let node = document.node(id) else { return slots }
        return slots.filter { slot in slot.slot.parent.map { !node.contains($0) } ?? true }
    }

    /// The closest visible slot within reach. The reach is in screen points, so it feels the same at any zoom.
    static func nearestSlot(
        to point: CGPoint, in slots: [FlowLayout.Slot],
        chartOrigin: CGPoint, scale: CGFloat, viewport: CGRect
    ) -> FlowSlot? {
        guard viewport.contains(point) else { return nil }
        return slots
            .map { (slot: $0.slot, center: screenPoint($0.center, chartOrigin: chartOrigin, scale: scale)) }
            .filter { viewport.contains($0.center) }
            .map { (slot: $0.slot, distance: hypot($0.center.x - point.x, $0.center.y - point.y)) }
            .filter { $0.distance <= snapRadius }
            .min { $0.distance < $1.distance }?.slot
    }

    static func action(for drag: BlockDrag, target: FlowSlot?, isOverTrash: Bool) -> DropAction? {
        switch drag {
        case .new(let type): target.map { .add(type, $0) }
        case .move(let id): isOverTrash ? .delete(id) : target.map { .move(id, $0) }
        }
    }

    /// How far to scroll each frame when the finger is close to an edge of the workspace.
    static func autoScroll(at point: CGPoint, viewport: CGRect) -> CGVector {
        guard viewport.contains(point) else { return .zero }
        let edge: CGFloat = 36
        func speed(_ value: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat {
            if value < low + edge { return -(low + edge - value) / edge * 8 }
            if value > high - edge { return (value - high + edge) / edge * 8 }
            return 0
        }
        return CGVector(
            dx: speed(point.x, viewport.minX, viewport.maxX),
            dy: speed(point.y, viewport.minY, viewport.maxY)
        )
    }
}
