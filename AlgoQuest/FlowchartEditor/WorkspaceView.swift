import SwiftUI

/// The flowchart. Blocks are dropped on the "+" marks that show along the arrows during a drag.
struct WorkspaceView: View {
    let model: PlayModel
    let session: BlockDragSession
    @Binding var editedBlock: FlowchartBlock?

    /// `nil` until the child zooms.
    @State private var chosenZoom: CGFloat?
    @GestureState private var pinch: CGFloat = 1
    /// The block picked up with VoiceOver or Switch Control, waiting for a place.
    @State private var pickedID: UUID?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSize

    /// Bigger to start with on an iPad.
    private var zoom: CGFloat { chosenZoom ?? (verticalSize == .compact ? 1 : 1.4) }

    private var scale: CGFloat { min(max(zoom * pinch, 0.5), 1.6) }

    var body: some View {
        let layout = FlowLayout(model.document)
        GeometryReader { area in
            ScrollViewReader { proxy in
                ScrollView([.horizontal, .vertical]) {
                    chart(layout)
                        .frame(width: layout.size.width, height: layout.size.height)
                        .scaleEffect(scale, anchor: .topLeading)
                        .frame(
                            width: layout.size.width * scale, height: layout.size.height * scale,
                            alignment: .topLeading
                        )
                        .background { ScrollProbe(session: session) }
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                            session.chartOrigin = $0.origin
                        }
                        // Room to scroll the last block clear of the zoom buttons.
                        .padding(.bottom, 52)
                        .frame(minWidth: area.size.width, minHeight: area.size.height, alignment: .top)
                }
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { session.viewport = $0 }
                .onChange(of: scale, initial: true) { session.scale = scale }
                .onChange(of: model.activeBlockID) { _, id in
                    guard let id else { return }
                    withAnimation { proxy.scrollTo(id, anchor: .center) }
                }
            }
        }
        .gesture(
            MagnifyGesture()
                .updating($pinch) { value, state, _ in state = value.magnification }
                .onEnded { chosenZoom = min(max(zoom * $0.magnification, 0.5), 1.6) }
        )
        .background(Color(.systemBackground))
        .overlay(alignment: .bottomTrailing) { zoomButtons }
        .overlay(alignment: .bottomLeading) { trash }
        .overlay(alignment: .top) { nudgeBubble }
    }

    private func chart(_ layout: FlowLayout) -> some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in draw(layout, in: context) }
                .accessibilityHidden(true)
            ForEach(layout.labels) { label in
                Text(label.text)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .fixedSize()
                    .placed(at: label.center, size: CGSize(width: 44, height: 18))
                    .accessibilityHidden(true)
            }
            ForEach(layout.shapes) { shape in
                blockButton(shape)
            }
            if model.canEdit {
                ForEach(layout.slots) { slot in
                    slotView(slot.slot)
                        .placed(at: slot.center, size: CGSize(width: 44, height: 40))
                }
                if showsDropHint, let slot = layout.slots.first {
                    DropHint(isHighlighted: session.isNudging)
                        .placed(at: slot.center, size: CGSize(width: 116, height: 34))
                }
            }
        }
    }

    /// An empty chart says where the first block goes. A drag shows the "+" marks instead.
    private var showsDropHint: Bool {
        model.canEdit && model.document.nodes.isEmpty && !session.isDragging
    }

    @ViewBuilder
    private var nudgeBubble: some View {
        if session.isNudging {
            Text("Drag me to the arrow!")
                .font(.system(.headline, design: .rounded))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .foregroundStyle(.white)
                .background(Color.accentColor, in: PixelBox(step: 3))
                .padding(8)
                .allowsHitTesting(false)
                .onAppear { AccessibilityNotification.Announcement("Drag me to the arrow!").post() }
        }
    }

    // MARK: Blocks

    @ViewBuilder
    private func blockButton(_ shape: FlowLayout.Shape) -> some View {
        let block = shape.block
        let isTerminal = block.type == .start || block.type == .end
        let view = BlockShape(block: block, isActive: block.id == model.activeBlockID)
            .placed(at: CGPoint(x: shape.frame.midX, y: shape.frame.midY), size: shape.frame.size)
            .id(block.id)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(block.label == block.type.title ? block.label : "\(block.type.title): \(block.label)")
            .accessibilityIdentifier("block-\(block.type.title)")

        if isTerminal || !model.canEdit {
            view
        } else {
            BlockShape(block: block, isActive: block.id == model.activeBlockID)
                .opacity(session.isDragging && session.item == .move(block.id) ? 0.35 : 1)
                .overlay {
                    DragHandle(
                        onTap: { editedBlock = block },
                        onBegin: { session.begin(.move(block.id), at: $0, in: model.document) },
                        onMove: { session.move(to: $0) },
                        onEnd: { session.end(cancelled: $0) }
                    )
                    .accessibilityHidden(true)
                }
                .placed(at: CGPoint(x: shape.frame.midX, y: shape.frame.midY), size: shape.frame.size)
                .id(block.id)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(label(for: block))
                .accessibilityIdentifier("block-\(block.type.title)")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { editedBlock = block }
                .accessibilityAction(named: "Pick up to move") { pickedID = block.id }
                .accessibilityAction(named: "Delete") { model.edit { $0.remove(block.id) } }
        }
    }

    private func label(for block: FlowchartBlock) -> String {
        block.label == block.type.title ? block.label : "\(block.type.title): \(block.label)"
    }

    // MARK: Slots

    private func slotView(_ slot: FlowSlot) -> some View {
        let isTargeted = session.target == slot
        let isShown = session.isDragging && session.slots.contains { $0.slot == slot }
            || session.isNudging && !showsDropHint
        return ZStack {
            Color.clear
            Image(systemName: "plus.circle.fill")
                .font(.system(size: isTargeted ? 36 : 24))
                .symbolRenderingMode(.palette)
                .foregroundStyle(.white, isTargeted ? Color.accentColor : Color(.systemGray2))
                .opacity(isShown ? 1 : 0)
                .animation(reduceMotion ? nil : .snappy(duration: 0.15), value: isTargeted)
        }
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Place for a block")
        .accessibilityIdentifier("slot-\(slot.parent == nil ? "main" : slot.branch == .inner ? "inner" : "otherwise")-\(slot.index)")
        .accessibilityActions {
            if let pickedID, let node = model.document.node(pickedID),
               slot.parent.map({ !node.contains($0) }) ?? true {
                Button("Put \(label(for: node.block)) here") {
                    model.edit { $0.move(pickedID, to: slot) }
                    self.pickedID = nil
                }
            }
            ForEach(model.level.tools, id: \.self) { type in
                Button("Add \(type.title)") { editedBlock = model.add(type, at: slot) }
            }
        }
    }

    private var trash: some View {
        var isShown = false
        if session.isDragging, case .move = session.item { isShown = true }
        return Label("Delete", systemImage: "trash.fill")
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .frame(height: 52)
            .background(Color.red.opacity(session.isOverTrash ? 1 : 0.7), in: Capsule())
            .scaleEffect(session.isOverTrash && !reduceMotion ? 1.15 : 1)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { session.trashFrame = $0 }
            .padding(8)
            .opacity(isShown ? 1 : 0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    // MARK: Arrows

    private func draw(_ layout: FlowLayout, in context: GraphicsContext) {
        let color = GraphicsContext.Shading.color(Color(.systemGray))
        for line in layout.lines {
            context.stroke(Path { $0.addLines(line.points) }, with: color, lineWidth: 2.5)
            guard line.hasArrow, let tip = line.points.last, let from = line.points.dropLast().last else { continue }
            let angle = atan2(tip.y - from.y, tip.x - from.x)
            var head = Path()
            head.move(to: tip)
            for turn in [2.65, -2.65] {
                head.addLine(to: CGPoint(x: tip.x + 11 * cos(angle + turn), y: tip.y + 11 * sin(angle + turn)))
            }
            head.closeSubpath()
            context.fill(head, with: color)
        }
        for join in layout.joins {
            let circle = Path(ellipseIn: CGRect(x: join.x - 9, y: join.y - 9, width: 18, height: 18))
            context.fill(circle, with: .color(Color(hex: 0xFFD8D8)))
            context.stroke(circle, with: .color(Color(hex: 0xA07070)), lineWidth: 1.5)
        }
    }

    private var zoomButtons: some View {
        HStack(spacing: 0) {
            Button { withAnimation { chosenZoom = max(zoom - 0.2, 0.5) } } label: {
                Image(systemName: "minus.magnifyingglass").frame(width: 44, height: 44)
            }
            .accessibilityLabel("Zoom out")
            Button { withAnimation { chosenZoom = min(zoom + 0.2, 1.6) } } label: {
                Image(systemName: "plus.magnifyingglass").frame(width: 44, height: 44)
            }
            .accessibilityLabel("Zoom in")
        }
        .background(.thinMaterial, in: Capsule())
        .padding(8)
    }
}

/// The dashed "Drop here" box. It pulses a few times and then stays still, to save power.
private struct DropHint: View {
    let isHighlighted: Bool
    @State private var isPulsing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text("Drop here")
            .font(.system(size: 14, weight: .bold, design: .rounded))
            .foregroundStyle(isHighlighted ? Color.white : Color.accentColor)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(isHighlighted ? Color.accentColor : Color(.systemBackground), in: RoundedRectangle(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
            }
            .scaleEffect(isPulsing ? 1.08 : 1)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 0.7).repeatCount(9, autoreverses: true)) { isPulsing = true }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

private extension View {
    /// Real layout frames, unlike `position`, so scrolling to a block works.
    func placed(at center: CGPoint, size: CGSize) -> some View {
        frame(width: size.width, height: size.height)
            .alignmentGuide(.leading) { _ in size.width / 2 - center.x }
            .alignmentGuide(.top) { _ in size.height / 2 - center.y }
    }
}
