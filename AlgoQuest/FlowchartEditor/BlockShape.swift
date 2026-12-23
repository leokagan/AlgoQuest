import SwiftUI

/// The shapes and colours Flowgorithm uses.
struct BlockShape: View {
    let block: FlowchartBlock
    var isActive = false

    var body: some View {
        ZStack {
            outline.fill(fill)
                .shadow(color: .black.opacity(0.22), radius: 0, x: 0, y: 3)
            if block.type == .declare { declareLines.stroke(stroke, lineWidth: 1.5).clipped() }
            outline.stroke(isActive ? Color.accentColor : stroke, lineWidth: isActive ? 5 : 2)
            Text(block.label)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(Color(white: 0.1))
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .multilineTextAlignment(.center)
                .padding(.horizontal, horizontalPadding)
                .padding(.top, block.type == .declare ? 8 : 0)
                .padding(.leading, block.type == .declare ? 8 : 0)
        }
        .shadow(color: isActive ? .accentColor.opacity(0.6) : .clear, radius: 8)
        .contentShape(outline)
    }

    private var horizontalPadding: CGFloat {
        switch block.type {
        case .ifBlock: 30
        case .read, .write, .forLoop, .whileLoop: 20
        default: 6
        }
    }

    private var outline: AnyShape {
        switch block.type {
        case .start, .end: AnyShape(Capsule())
        case .declare, .assignment: AnyShape(Rectangle())
        case .read, .write: AnyShape(PolygonShape { [
            CGPoint(x: $0.minX + 18, y: $0.minY), CGPoint(x: $0.maxX, y: $0.minY),
            CGPoint(x: $0.maxX - 18, y: $0.maxY), CGPoint(x: $0.minX, y: $0.maxY)
        ] })
        case .ifBlock: AnyShape(PolygonShape { [
            CGPoint(x: $0.midX, y: $0.minY), CGPoint(x: $0.maxX, y: $0.midY),
            CGPoint(x: $0.midX, y: $0.maxY), CGPoint(x: $0.minX, y: $0.midY)
        ] })
        case .forLoop, .whileLoop: AnyShape(PolygonShape { [
            CGPoint(x: $0.minX + 18, y: $0.minY), CGPoint(x: $0.maxX - 18, y: $0.minY),
            CGPoint(x: $0.maxX, y: $0.midY), CGPoint(x: $0.maxX - 18, y: $0.maxY),
            CGPoint(x: $0.minX + 18, y: $0.maxY), CGPoint(x: $0.minX, y: $0.midY)
        ] })
        }
    }

    private var declareLines: Path {
        Path { path in
            path.move(to: CGPoint(x: 0, y: 9))
            path.addLine(to: CGPoint(x: 1000, y: 9))
            path.move(to: CGPoint(x: 9, y: 0))
            path.addLine(to: CGPoint(x: 9, y: 1000))
        }
    }

    private var colors: (fill: UInt32, stroke: UInt32) {
        switch block.type {
        case .start, .end: (0xE4CCFF, 0x6B3FA0)
        case .declare, .assignment: (0xFFF3A8, 0x8A7400)
        case .read: (0xC4E1FF, 0x1F5F9E)
        case .write: (0xCCF4CC, 0x24753A)
        case .ifBlock: (0xFFCDCD, 0xA8323A)
        case .forLoop, .whileLoop: (0xFFDCA6, 0x9C5700)
        }
    }

    private var fill: Color { Color(hex: colors.fill) }
    private var stroke: Color { Color(hex: colors.stroke) }
}

private struct PolygonShape: Shape {
    let points: @Sendable (CGRect) -> [CGPoint]

    func path(in rect: CGRect) -> Path {
        Path { path in
            path.addLines(points(rect))
            path.closeSubpath()
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
