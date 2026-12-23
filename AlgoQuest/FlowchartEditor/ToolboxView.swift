import SwiftUI

/// Blocks are dragged from here into the flowchart.
struct ToolboxView: View {
    let model: PlayModel
    let session: BlockDragSession
    @Binding var editedBlock: FlowchartBlock?
    @Environment(\.verticalSizeClass) private var verticalSize

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                ForEach(model.level.tools, id: \.self) { type in
                    // Scaled as a whole, so the text grows too.
                    BlockShape(block: FlowchartBlock(type: type))
                        .frame(width: 118, height: type == .ifBlock ? 60 : 44)
                        .scaleEffect(zoom)
                        .frame(width: 118 * zoom, height: (type == .ifBlock ? 60 : 44) * zoom)
                        .padding(4)
                        .opacity(session.isDragging && session.item == .new(type) ? 0.4 : 1)
                        .overlay {
                            if model.canEdit {
                                DragHandle(
                                    yields: .vertical,
                                    onTap: { session.nudge() },
                                    onBegin: { session.begin(.new(type), at: $0, in: model.document) },
                                    onMove: { session.move(to: $0) },
                                    onEnd: { session.end(cancelled: $0) }
                                )
                                .accessibilityHidden(true)
                            }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(type.title) block")
                        .accessibilityHint("Drag into the flowchart")
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { addAtEnd(type) }
                        .accessibilityIdentifier("tool-\(type.title)")
                }
            }
            .padding(8)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: 118 * zoom + 24)
        .frame(maxHeight: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
    }

    private var zoom: CGFloat { verticalSize == .compact ? 1 : 1.5 }

    private func addAtEnd(_ type: BlockType) {
        editedBlock = model.add(type, at: FlowSlot(parent: nil, index: model.document.nodes.count))
    }
}
