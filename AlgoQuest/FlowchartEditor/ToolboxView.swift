import SwiftUI

struct ToolboxView: View {
    let tools: [BlockType]
    @Binding var selection: BlockType?

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                ForEach(tools, id: \.self) { type in
                    Button {
                        selection = selection == type ? nil : type
                    } label: {
                        BlockShape(block: FlowchartBlock(type: type), isActive: selection == type)
                            .frame(width: 118, height: type == .ifBlock ? 60 : 44)
                            .padding(4)
                    }
                    .buttonStyle(.plain)
                    .draggable(BlockDrag.new(type).text)
                    .accessibilityLabel("\(type.title) block")
                    .accessibilityAddTraits(selection == type ? .isSelected : [])
                    .accessibilityIdentifier("tool-\(type.title)")
                }
            }
            .padding(8)
        }
        .frame(width: 142)
        .pixelPanel()
    }
}
