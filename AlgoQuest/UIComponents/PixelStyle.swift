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
            .background {
                ZStack(alignment: .bottom) {
                    fill
                    Color.black.opacity(0.22).frame(height: 6)
                }
                .clipShape(PixelBox())
            }
            .overlay { PixelBox().strokeBorder(Color(hex: PixelArt.ink), lineWidth: 3) }
            .background {
                PixelBox().fill(Color.black.opacity(0.3)).offset(y: configuration.isPressed ? 1 : 4)
            }
            .offset(y: configuration.isPressed ? 3 : 0)
            .contentShape(Rectangle())
    }
}

/// Sky, hills, clouds and ground behind the menu and the ending.
struct PixelBackdrop: View {
    var world: World = .basics

    var body: some View {
        let theme = WorldTheme(world)
        GeometryReader { area in
            let width = area.size.width, height = area.size.height
            ZStack(alignment: .bottomLeading) {
                Color(hex: theme.sky)
                if theme.isNight {
                    ForEach(0..<24, id: \.self) { index in
                        Rectangle().fill(Color(hex: 0xFFF3B0))
                            .frame(width: 3, height: 3)
                            .position(x: width * CGFloat((index * 37) % 101) / 101, y: height * CGFloat((index * 53) % 67) / 110)
                    }
                }
                Group {
                    PixelImage(image: PixelArt.cloud, height: 44).position(x: width * 0.14, y: height * 0.2)
                    PixelImage(image: PixelArt.cloud, height: 32).position(x: width * 0.84, y: height * 0.28)
                }
                .opacity(theme.isNight ? 0.35 : 0.9)
                .drifting(by: 12, duration: 14)
                PixelHills(phase: 0.6).fill(Color(hex: theme.farHill)).frame(height: height * 0.34).padding(.bottom, 40)
                PixelHills(phase: 3.4).fill(Color(hex: theme.nearHill)).frame(height: height * 0.2).padding(.bottom, 40)
                PixelGround(world: world, height: 48)
            }
            .frame(width: width, height: height, alignment: .bottomLeading)
            .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// A row of ground tiles as wide as its space.
struct PixelGround: View {
    let world: World
    let height: CGFloat

    /// Sizes can be zero or not finite for a moment during layout.
    static func tileCount(width: CGFloat, height: CGFloat) -> Int {
        let count = width / height
        guard count.isFinite, count > 0, height > 0 else { return 0 }
        return Int(min(count, 500)) + 1
    }

    var body: some View {
        let theme = WorldTheme(world)
        Color.clear
            .frame(height: height)
            .overlay(alignment: .leading) {
                GeometryReader { area in
                    HStack(spacing: 0) {
                        ForEach(0..<Self.tileCount(width: area.size.width, height: height), id: \.self) { _ in
                            PixelImage(image: PixelArt.ground(theme), height: height)
                        }
                    }
                    .fixedSize()
                }
            }
            .clipped()
            .accessibilityHidden(true)
    }
}

/// Rolling hills cut into square steps.
struct PixelHills: Shape {
    var phase: CGFloat = 0
    var step: CGFloat = 8

    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            var x = rect.minX
            while x < rect.maxX {
                let wave = 0.62 + 0.38 * sin((x - rect.minX) / 90 + phase)
                let y = rect.maxY - (rect.height * wave / step).rounded() * step
                path.addLine(to: CGPoint(x: x, y: y))
                path.addLine(to: CGPoint(x: min(x + step, rect.maxX), y: y))
                x += step
            }
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}
