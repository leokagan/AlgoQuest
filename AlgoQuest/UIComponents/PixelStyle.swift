import SwiftUI

/// A box with stepped corners, like a panel in a retro game.
struct PixelBox: InsettableShape {
    var step: CGFloat = 4
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: inset, dy: inset)
        let s = step
        return Path { path in
            path.addLines([
                CGPoint(x: r.minX + 2 * s, y: r.minY), CGPoint(x: r.maxX - 2 * s, y: r.minY),
                CGPoint(x: r.maxX - 2 * s, y: r.minY + s), CGPoint(x: r.maxX - s, y: r.minY + s),
                CGPoint(x: r.maxX - s, y: r.minY + 2 * s), CGPoint(x: r.maxX, y: r.minY + 2 * s),
                CGPoint(x: r.maxX, y: r.maxY - 2 * s), CGPoint(x: r.maxX - s, y: r.maxY - 2 * s),
                CGPoint(x: r.maxX - s, y: r.maxY - s), CGPoint(x: r.maxX - 2 * s, y: r.maxY - s),
                CGPoint(x: r.maxX - 2 * s, y: r.maxY), CGPoint(x: r.minX + 2 * s, y: r.maxY),
                CGPoint(x: r.minX + 2 * s, y: r.maxY - s), CGPoint(x: r.minX + s, y: r.maxY - s),
                CGPoint(x: r.minX + s, y: r.maxY - 2 * s), CGPoint(x: r.minX, y: r.maxY - 2 * s),
                CGPoint(x: r.minX, y: r.minY + 2 * s), CGPoint(x: r.minX + s, y: r.minY + 2 * s),
                CGPoint(x: r.minX + s, y: r.minY + s), CGPoint(x: r.minX + 2 * s, y: r.minY + s)
            ])
            path.closeSubpath()
        }
    }

    func inset(by amount: CGFloat) -> PixelBox {
        PixelBox(step: step, inset: inset + amount)
    }
}

extension View {
    func pixelPanel(_ fill: Color = Color(.secondarySystemGroupedBackground), border: Color = Color(hex: PixelArt.ink)) -> some View {
        background(fill, in: PixelBox())
            .clipShape(PixelBox())
            .overlay { PixelBox().strokeBorder(border, lineWidth: 3).allowsHitTesting(false) }
    }
}

struct PixelButtonStyle: ButtonStyle {
    var fill = Color.accentColor
    var text = Color.white

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.title3, design: .monospaced, weight: .heavy))
            .foregroundStyle(text)
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
            .background(fill, in: PixelBox())
            .overlay { PixelBox().strokeBorder(Color(hex: PixelArt.ink), lineWidth: 3) }
            .offset(y: configuration.isPressed ? 3 : 0)
            .contentShape(Rectangle())
    }
}

/// Sky, clouds and ground behind the menu and the ending.
struct PixelBackdrop: View {
    var world: World = .basics

    var body: some View {
        let theme = WorldTheme(world)
        GeometryReader { area in
            ZStack(alignment: .bottomLeading) {
                Color(hex: theme.sky)
                PixelImage(image: PixelArt.cloud, height: 48).position(x: area.size.width * 0.16, y: area.size.height * 0.2)
                PixelImage(image: PixelArt.cloud, height: 36).position(x: area.size.width * 0.84, y: area.size.height * 0.3)
                PixelImage(image: PixelArt.bush(theme), height: 40).offset(x: area.size.width * 0.08, y: -48)
                PixelImage(image: PixelArt.bush(theme), height: 30).offset(x: area.size.width * 0.78, y: -48)
                HStack(spacing: 0) {
                    ForEach(0..<Int(area.size.width / 48) + 1, id: \.self) { _ in
                        PixelImage(image: PixelArt.ground(theme), height: 48)
                    }
                }
                .fixedSize()
            }
            .frame(width: area.size.width, height: area.size.height, alignment: .bottomLeading)
            .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}
