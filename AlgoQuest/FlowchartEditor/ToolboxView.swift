import SwiftUI

/// Blocks are dragged from here into the flowchart.
struct ToolboxView: View {
    let model: PlayModel
    let session: BlockDragSession
    @Binding var editedBlock: FlowchartBlock?

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                ForEach(model.level.tools, id: \.self) { type in
                    BlockShape(block: FlowchartBlock(type: type))
                        .frame(width: 118, height: type == .ifBlock ? 60 : 44)
                        .padding(4)
                        .opacity(session.isDragging && session.item == .new(type) ? 0.4 : 1)
                        .overlay {
                            if model.canEdit {
                                DragHandle(
                                    yields: .vertical,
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
        .frame(width: 142)
        .pixelPanel()
    }

    private func addAtEnd(_ type: BlockType) {
        editedBlock = model.add(type, at: FlowSlot(parent: nil, index: model.document.nodes.count))
    }
}
