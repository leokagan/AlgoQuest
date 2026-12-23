import SwiftUI

/// The flowchart, Bolt beside the running block, and the values it changes.
struct ConceptStage: View {
    let clip: ConceptClip
    let frame: ClipFrame
    let progress: Double

    private struct Item: Identifiable {
        let block: FlowchartBlock
        /// -1 is the False side, 1 is the True side or a loop body.
        let side: Int
        let row: Int
        var id: UUID { block.id }
    }

    private let size = CGSize(width: 440, height: 250)

    var body: some View {
        GeometryReader { area in
            let scale = min(area.size.width / size.width, area.size.height / size.height)
            stage
                .frame(width: size.width, height: size.height)
                .scaleEffect(scale)
                .position(x: area.size.width / 2, y: area.size.height / 2)
        }
    }

    private var stage: some View {
        let items = layout
        let spacing = min(44, size.height / CGFloat((items.map(\.row).max() ?? 0) + 1))
        func point(_ item: Item) -> CGPoint {
            CGPoint(x: 185 + CGFloat(item.side) * 68, y: spacing * (CGFloat(item.row) + 0.5))
        }
        return ZStack {
            ForEach(items) { item in
                let isActive = item.block.id == frame.activeID
                BlockShape(block: item.block, isActive: isActive)
                    .frame(width: item.side == 0 ? 150 : 126, height: min(34, spacing - 6))
                    .scaleEffect(isActive ? 1 + 0.08 * progress : 1)
                    .position(point(item))
                if isActive, let answer = frame.answer {
                    tag(answer ? "True" : "False", fill: Color(hex: 0xFFD23F))
                        .position(x: point(item).x + 105, y: point(item).y)
                }
            }
            if let active = items.first(where: { $0.block.id == frame.activeID }) {
                PixelImage(image: PixelArt.robot(.happy, isJumping: progress < 1), height: 46)
                    .position(x: 30, y: point(active).y - 10 * sin(.pi * progress))
            }
            values.frame(width: 120).position(x: 375, y: size.height / 2)
        }
    }

    private var layout: [Item] {
        var items = [Item(block: clip.document.start, side: 0, row: 0)]
        var row = 1
        func add(_ nodes: [FlowNode], side: Int) {
            for node in nodes {
                items.append(Item(block: node.block, side: side, row: row))
                row += 1
                if node.block.type == .ifBlock {
                    // The two paths share their rows, True on the right.
                    for index in 0..<max(node.inner.count, node.otherwise.count) {
                        if node.inner.indices.contains(index) {
                            items.append(Item(block: node.inner[index].block, side: 1, row: row))
                        }
                        if node.otherwise.indices.contains(index) {
                            items.append(Item(block: node.otherwise[index].block, side: -1, row: row))
                        }
                        row += 1
                    }
                } else {
                    add(node.inner, side: 1)
                }
            }
        }
        add(clip.nodes, side: 0)
        items.append(Item(block: clip.document.end, side: 0, row: row))
        return items
    }

    private var values: some View {
        VStack(spacing: 8) {
            ForEach(frame.variables, id: \.name) { variable in
                VStack(spacing: 0) {
                    tag(variable.name, fill: .white)
                    tag(variable.value, fill: Color(hex: 0xFFF3B0))
                }
            }
            if !frame.output.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(frame.output.enumerated()), id: \.offset) { _, line in
                        Text(line)
                    }
                }
                .font(.system(size: 17, weight: .bold, design: .monospaced))
                .foregroundStyle(Color(hex: 0x7CFFB2))
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(hex: PixelArt.ink), in: PixelBox(step: 2))
            }
        }
    }

    private func tag(_ text: String, fill: Color) -> some View {
        Text(text)
            .font(.system(size: 17, weight: .heavy, design: .monospaced))
            .foregroundStyle(Color(hex: PixelArt.ink))
            .padding(.horizontal, 10)
            .padding(.vertical, 3)
            .background(fill, in: PixelBox(step: 2))
    }
}
