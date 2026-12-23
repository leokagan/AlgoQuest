import SwiftUI

/// The flowchart. Blocks are added on the "+" marks along the arrows.
struct WorkspaceView: View {
    let model: PlayModel
    @Binding var selectedTool: BlockType?
    @Binding var editedBlock: FlowchartBlock?

    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1
    @State private var targetedSlot: FlowSlot?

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
                        // Room to scroll the last block clear of the zoom buttons.
                        .padding(.bottom, 52)
                        .frame(minWidth: area.size.width, minHeight: area.size.height, alignment: .top)
                }
                .onChange(of: model.activeBlockID) { _, id in
                    guard let id else { return }
                    withAnimation { proxy.scrollTo(id, anchor: .center) }
                }
            }
        }
        .gesture(
            MagnifyGesture()
                .updating($pinch) { value, state, _ in state = value.magnification }
                .onEnded { zoom = min(max(zoom * $0.magnification, 0.5), 1.6) }
        )
        .pixelPanel(Color(.systemBackground))
        .overlay(alignment: .bottomTrailing) { zoomButtons }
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
            }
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
            view
                .onTapGesture { editedBlock = block }
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { editedBlock = block }
                .draggable(BlockDrag.move(block.id).text)
        }
    }

    // MARK: Slots

    @ViewBuilder
    private func slotView(_ slot: FlowSlot) -> some View {
        Group {
            if let tool = selectedTool {
                Button { add(tool, at: slot) } label: { plus(isBright: true, isTargeted: targetedSlot == slot) }
                    .accessibilityLabel("Add \(tool.title) here")
            } else {
                Menu {
                    ForEach(model.level.tools, id: \.self) { type in
                        Button(type.title) { add(type, at: slot) }
                    }
                } label: {
                    plus(isBright: false, isTargeted: targetedSlot == slot)
                }
                .accessibilityLabel("Add a block here")
            }
        }
        .accessibilityIdentifier("slot-\(slot.parent == nil ? "main" : slot.branch == .inner ? "inner" : "otherwise")-\(slot.index)")
        .dropDestination(for: String.self) { items, _ in
            drop(items.first, at: slot)
        } isTargeted: { isTargeted in
            if isTargeted { targetedSlot = slot } else if targetedSlot == slot { targetedSlot = nil }
        }
    }

    private func plus(isBright: Bool, isTargeted: Bool) -> some View {
        Image(systemName: "plus.circle.fill")
            .font(.system(size: isTargeted ? 34 : isBright ? 26 : 20))
            .symbolRenderingMode(.palette)
            .foregroundStyle(.white, isBright || isTargeted ? Color.accentColor : Color(.systemGray3))
            .frame(width: 44, height: 40)
            .contentShape(Rectangle())
    }

    private func add(_ type: BlockType, at slot: FlowSlot) {
        selectedTool = nil
        editedBlock = model.add(type, at: slot)
    }

    private func drop(_ text: String?, at slot: FlowSlot) -> Bool {
        targetedSlot = nil
        guard model.canEdit, let text, let drag = BlockDrag(text: text) else { return false }
        switch drag {
        case .new(let type):
            guard model.level.tools.contains(type) else { return false }
            add(type, at: slot)
        case .move(let id):
            model.edit { $0.move(id, to: slot) }
        }
        return true
    }

    // MARK: Arrows

    private func draw(_ layout: FlowLayout, in context: GraphicsContext) {
        let color = GraphicsContext.Shading.color(Color(.darkGray))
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
            Button { withAnimation { zoom = max(zoom - 0.2, 0.5) } } label: {
                Image(systemName: "minus.magnifyingglass").frame(width: 44, height: 40)
            }
            .accessibilityLabel("Zoom out")
            Button { withAnimation { zoom = min(zoom + 0.2, 1.6) } } label: {
                Image(systemName: "plus.magnifyingglass").frame(width: 44, height: 40)
            }
            .accessibilityLabel("Zoom in")
        }
        .background(.thinMaterial, in: Capsule())
        .padding(8)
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
