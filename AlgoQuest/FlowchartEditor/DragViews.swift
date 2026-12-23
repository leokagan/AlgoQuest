import SwiftUI
import UIKit

/// The block currently being dragged, shared by the toolbox, the workspace and the ghost.
@MainActor
@Observable
final class BlockDragSession {
    private(set) var item: BlockDrag?
    private(set) var block: FlowchartBlock?
    private(set) var point: CGPoint = .zero
    private(set) var target: FlowSlot?
    private(set) var slots: [FlowLayout.Slot] = []
    private(set) var isOverTrash = false
    private(set) var isReturning = false
    private(set) var lifts = 0
    /// A toolbox block was tapped: show how blocks are added.
    private(set) var isNudging = false
    private(set) var blockSize = CGSize(width: 130, height: 48)
    var scale: CGFloat = 1

    @ObservationIgnored var chartOrigin: CGPoint = .zero
    @ObservationIgnored var viewport: CGRect = .zero
    @ObservationIgnored var trashFrame: CGRect = .zero
    @ObservationIgnored weak var scrollView: UIScrollView?
    @ObservationIgnored var onDrop: ((DropAction) -> Void)?
    @ObservationIgnored private var start: CGPoint = .zero
    @ObservationIgnored private var finger: CGPoint = .zero
    @ObservationIgnored private var scrolling: Task<Void, Never>?
    @ObservationIgnored private var nudging: Task<Void, Never>?

    /// The ghost sits above the finger, so the finger does not hide it.
    private static let lift: CGFloat = 28

    var isDragging: Bool { item != nil && !isReturning }

    /// Where the ghost is drawn: it jumps onto the slot it would drop into.
    var ghostCenter: CGPoint {
        guard !isOverTrash, let slot = slots.first(where: { $0.slot == target }) else { return point }
        return DragLogic.screenPoint(slot.center, chartOrigin: chartOrigin, scale: scale)
    }

    func nudge() {
        isNudging = true
        nudging?.cancel()
        nudging = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2.5))
            if !Task.isCancelled { self?.isNudging = false }
        }
    }

    func begin(_ drag: BlockDrag, at location: CGPoint, in document: FlowDocument) -> Bool {
        guard !isDragging else { return false }
        switch drag {
        case .new(let type):
            block = FlowchartBlock(type: type)
            blockSize = CGSize(width: 130, height: type == .ifBlock ? 66 : 48)
        case .move(let id):
            guard let shape = FlowLayout(document).shapes.first(where: { $0.id == id }) else { return false }
            block = shape.block
            blockSize = shape.frame.size
        }
        slots = DragLogic.targets(for: drag, in: document)
        isNudging = false
        item = drag
        isReturning = false
        start = location
        lifts += 1
        move(to: location)
        scrolling?.cancel()
        scrolling = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(16))
                self?.autoScroll()
            }
        }
        return true
    }

    func move(to location: CGPoint) {
        guard isDragging else { return }
        finger = location
        point = CGPoint(x: location.x, y: location.y - Self.lift)
        retarget()
    }

    func end(cancelled: Bool) {
        guard isDragging, let item else { return }
        scrolling?.cancel()
        if !cancelled, let action = DragLogic.action(for: item, target: target, isOverTrash: isOverTrash) {
            reset()
            onDrop?(action)
        } else if UIAccessibility.isReduceMotionEnabled {
            reset()
        } else {
            let lift = lifts
            withAnimation(.easeOut(duration: 0.22)) {
                isReturning = true
                target = nil
                isOverTrash = false
                point = start
            } completion: { [weak self] in
                if self?.lifts == lift { self?.reset() }
            }
        }
    }

    func reset() {
        scrolling?.cancel()
        item = nil
        block = nil
        target = nil
        slots = []
        isOverTrash = false
        isReturning = false
    }

    private func retarget() {
        var overTrash = false
        if case .move = item {
            let area = trashFrame.insetBy(dx: -16, dy: -16)
            overTrash = area.contains(finger) || area.contains(point)
        }
        let nearest = overTrash ? nil : DragLogic.nearestSlot(
            to: point, in: slots, chartOrigin: chartOrigin, scale: scale, viewport: viewport
        )
        if isOverTrash != overTrash { isOverTrash = overTrash }
        if target != nearest { target = nearest }
    }

    private func autoScroll() {
        guard isDragging, !isOverTrash else { return }
        if let scrollView {
            let speed = DragLogic.autoScroll(at: finger, viewport: viewport)
            let inset = scrollView.adjustedContentInset
            func clamp(_ value: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat { min(max(value, low), max(low, high)) }
            let old = scrollView.contentOffset
            let new = CGPoint(
                x: clamp(old.x + speed.dx, -inset.left, scrollView.contentSize.width - scrollView.bounds.width + inset.right),
                y: clamp(old.y + speed.dy, -inset.top, scrollView.contentSize.height - scrollView.bounds.height + inset.bottom)
            )
            if speed != .zero, new != old { scrollView.contentOffset = new }
        }
        retarget()
    }
}

/// A clear layer that starts a drag as soon as the finger moves.
/// UIKit, because SwiftUI gestures cannot share a touch reliably with a scroll view on iOS 17.
struct DragHandle: UIViewRepresentable {
    /// Swipes along this axis scroll the surrounding list instead, if it has anything to scroll.
    var yields: Axis?
    var onTap: (() -> Void)?
    /// Locations are global.
    let onBegin: (CGPoint) -> Bool
    let onMove: (CGPoint) -> Void
    let onEnd: (_ cancelled: Bool) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.pan))
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        view.addGestureRecognizer(pan)
        view.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tap)))
        return view
    }

    func updateUIView(_ view: UIView, context: Context) {
        context.coordinator.handle = self
    }

    static func dismantleUIView(_ view: UIView, coordinator: Coordinator) {
        coordinator.finish(cancelled: true)
    }

    @MainActor
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var handle: DragHandle
        private var isDragging = false

        init(_ handle: DragHandle) { self.handle = handle }

        @objc func tap() { handle.onTap?() }

        @objc func pan(_ pan: UIPanGestureRecognizer) {
            let location = pan.location(in: nil)
            switch pan.state {
            case .began: isDragging = handle.onBegin(location)
            case .changed: if isDragging { handle.onMove(location) }
            case .ended: finish(cancelled: false)
            case .cancelled, .failed: finish(cancelled: true)
            default: break
            }
        }

        func finish(cancelled: Bool) {
            guard isDragging else { return }
            isDragging = false
            handle.onEnd(cancelled)
        }

        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let axis = handle.yields, let pan = recognizer as? UIPanGestureRecognizer,
                  let scroll = pan.view?.enclosingScrollView else { return true }
            let velocity = pan.velocity(in: nil)
            switch axis {
            case .vertical:
                return scroll.contentSize.height <= scroll.bounds.height + 1 || abs(velocity.x) > abs(velocity.y)
            case .horizontal:
                return scroll.contentSize.width <= scroll.bounds.width + 1 || abs(velocity.y) > abs(velocity.x)
            }
        }

        /// Scrolling, sheet and back swipes wait until this drag has given up.
        func gestureRecognizer(
            _ recognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer
        ) -> Bool {
            recognizer is UIPanGestureRecognizer && other is UIPanGestureRecognizer && !(other.delegate is Coordinator)
        }
    }
}

/// Finds the scroll view around the flowchart, for scrolling while dragging.
struct ScrollProbe: UIViewRepresentable {
    let session: BlockDragSession

    func makeUIView(context: Context) -> Probe {
        let view = Probe()
        view.session = session
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: Probe, context: Context) {}

    final class Probe: UIView {
        weak var session: BlockDragSession?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window != nil { session?.scrollView = enclosingScrollView }
        }
    }
}

private extension UIView {
    var enclosingScrollView: UIScrollView? {
        sequence(first: self, next: \.superview).lazy.compactMap { $0 as? UIScrollView }.first
    }
}

/// The block following the finger, drawn above everything.
struct DragGhost: View {
    let session: BlockDragSession
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { area in
            if let block = session.block {
                let origin = area.frame(in: .global).origin
                let center = session.ghostCenter
                BlockShape(block: block, isActive: session.target != nil)
                    .frame(width: session.blockSize.width, height: session.blockSize.height)
                    .scaleEffect(session.scale * (session.isOverTrash ? 0.6 : 1))
                    .opacity(0.85)
                    .shadow(radius: 6, y: 4)
                    .position(x: center.x - origin.x, y: center.y - origin.y)
                    .animation(reduceMotion ? nil : .snappy(duration: 0.12), value: session.target)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
