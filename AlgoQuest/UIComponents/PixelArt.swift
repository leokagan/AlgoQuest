import SwiftUI
import UIKit

/// Original pixel art, drawn as text: one character per pixel, "." is transparent.
@MainActor
enum PixelArt {
    enum Face {
        case calm, happy, puzzled
    }

    static let ink: UInt32 = 0x2A2438

    private static let palette: [Character: UInt32] = [
        "K": ink, "W": 0xF4F4F4, "D": 0x8A90A0, "B": 0x2F8F5B, "b": 0x7ED6A0,
        "G": 0x7CFFB2, "R": 0xF0524F, "Y": 0xFFD23F, "y": 0xE89B1C, "L": 0xFFF3B0,
        "N": 0x8A5230, "n": 0x5E3520, "S": 0x1D3B2E, "w": 0xD8ECFF
    ]
    private static var cache: [String: UIImage] = [:]

    static func robot(_ face: Face, isJumping: Bool = false) -> UIImage {
        let eyes, mouth: String
        switch face {
        case .calm: (eyes, mouth) = (".KWSGSSGSWK.", ".KWSSGGSSWK.")
        case .happy: (eyes, mouth) = (".KWSGSSGSWK.", ".KWGGGGGGWK.")
        case .puzzled: (eyes, mouth) = (".KWSGSSSSWK.", ".KWSSSGGSWK.")
        }
        let legs = isJumping
            ? [".KDDK..KDDK.", ".KKK....KKK."]
            : ["..KDDKKDDK..", "..KKKKKKKK.."]
        return image("robot-\(face)-\(isJumping)", [
            ".....RR.....",
            ".....KK.....",
            "..KKKKKKKK..",
            ".KWWWWWWWWK.",
            ".KWSSSSSSWK.",
            eyes,
            ".KWSGSSGSWK.",
            mouth,
            ".KWWWWWWWWK.",
            "..KKKKKKKK..",
            ".KKBBBBBBKK.",
            "KbKBBYYBBKbK",
            "KbKBBYYBBKbK",
            ".KKBBBBBBKK."
        ] + legs)
    }

    /// Three frames that make the coin spin.
    static var coin: [UIImage] {
        [
            image("coin0", ["..KKKK..", ".KYYYYK.", "KYLyyYYK", "KYLyyYYK", "KYLyyYYK", "KYLyyYYK", ".KYYYYK.", "..KKKK.."]),
            image("coin1", ["...KK...", "..KYYK..", ".KYLyYK.", ".KYLyYK.", ".KYLyYK.", ".KYLyYK.", "..KYYK..", "...KK..."]),
            image("coin2", ["...KK...", "...KK...", "...YK...", "...YK...", "...YK...", "...YK...", "...KK...", "...KK..."])
        ]
    }

    static var star: UIImage {
        image("star", [
            "....KK....", "....KK....", "...KYYK...", "KKKKYYKKKK", "KYLYYYYYYK",
            ".KYYKKYYK.", "..KYYYYK..", ".KYYYYYYK.", ".KYYKKYYK.", ".KKK..KKK."
        ])
    }

    static func door(isOpen: Bool) -> UIImage {
        let fill = isOpen ? "L" : "N", line = isOpen ? "Y" : "n", knob = isOpen ? "L" : "Y"
        let plain = "KN" + String(repeating: fill, count: 3) + line + line + String(repeating: fill, count: 3) + "NK"
        let handle = "KN" + String(repeating: fill, count: 3) + line + line + fill + knob + fill + "NK"
        return image("door-\(isOpen)", [
            "...KKKKKK...", "..KNNNNNNK..", ".KN\(fill)\(fill)\(line)\(line)\(fill)\(fill)NK."
        ] + Array(repeating: plain, count: 6) + [handle, handle] + Array(repeating: plain, count: 5))
    }

    static var cloud: UIImage {
        image("cloud", [
            "......WWWW........", "....WWWWWWWW.WW...", "..WWWWWWWWWWWWWW..", ".WWWWWWWWWWWWWWWW.",
            "WWWWWWWWWWWWWWWWWW", ".wwwwwwwwwwwwwwww."
        ])
    }

    /// Ground with a ragged grass edge on top.
    static func ground(_ theme: WorldTheme, isPlatform: Bool = false) -> UIImage {
        let top = ["gggggggggggggggg", "gGgggggGgggggGgg", "GGgGGgGGGgGgGGGg", "sGssGsssGssGssGs"]
        let soil = [
            "ssssssssssssssss", "ssSSssssssssssss", "ssssssssssSSssss", "ssssssssssssssss",
            "sssssSSsssssssss", "ssssssssssssssSs", "sSssssssssssssss", "sssssssssSSsssss",
            "ssssssssssssssss", "sssSssssssssssss", "ssssssssssssSsss", "ssssssssssssssss"
        ]
        return image(
            "ground-\(theme.grass)-\(theme.soil)-\(isPlatform)",
            isPlatform ? top + ["SsssSssssSsssssS", "KKKKKKKKKKKKKKKK"] : top + soil,
            extra: ["g": theme.grass, "G": theme.darkGrass, "s": theme.soil, "S": theme.darkSoil]
        )
    }

    static func bush(_ theme: WorldTheme) -> UIImage {
        image("bush-\(theme.grass)", [
            ".....gggg.......", "...ggggGggg.gg..", ".gggGggggggggGg.", "ggggggggGggggggg", "GgGggGggggGggGgG"
        ], extra: ["g": theme.grass, "G": theme.darkGrass])
    }

    static var title: UIImage {
        let letters: [Character: [String]] = [
            "A": [".XXX.", "X...X", "X...X", "XXXXX", "X...X", "X...X", "X...X"],
            "L": ["X....", "X....", "X....", "X....", "X....", "X....", "XXXXX"],
            "G": [".XXXX", "X....", "X....", "X.XXX", "X...X", "X...X", ".XXXX"],
            "O": [".XXX.", "X...X", "X...X", "X...X", "X...X", "X...X", ".XXX."],
            "Q": [".XXX.", "X...X", "X...X", "X...X", "X.X.X", "X..X.", ".XX.X"],
            "U": ["X...X", "X...X", "X...X", "X...X", "X...X", "X...X", ".XXX."],
            "E": ["XXXXX", "X....", "X....", "XXXX.", "X....", "X....", "XXXXX"],
            "S": [".XXXX", "X....", "X....", ".XXX.", "....X", "....X", "XXXX."],
            "T": ["XXXXX", "..X..", "..X..", "..X..", "..X..", "..X..", "..X.."],
            " ": Array(repeating: "...", count: 7)
        ]
        let rows = (0..<7).map { row in
            "ALGO QUEST".compactMap { letters[$0]?[row] }.joined(separator: ".")
        }
        // A dark copy one pixel down makes the letters pop.
        let width = rows[0].count
        var pixels = Array(repeating: Array(repeating: Character("."), count: width), count: 8)
        for (offset, color) in [(1, Character("K")), (0, Character("Y"))] {
            for (y, row) in rows.enumerated() {
                for (x, pixel) in row.enumerated() where pixel == "X" { pixels[y + offset][x] = color }
            }
        }
        return image("title", pixels.map { String($0) })
    }

    private static func image(_ name: String, _ rows: [String], extra: [Character: UInt32] = [:]) -> UIImage {
        if let cached = cache[name] { return cached }
        let colors = palette.merging(extra) { $1 }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let size = CGSize(width: rows.map(\.count).max() ?? 1, height: rows.count)
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            for (y, row) in rows.enumerated() {
                for (x, character) in row.enumerated() {
                    guard let hex = colors[character] else { continue }
                    UIColor(Color(hex: hex)).setFill()
                    context.fill(CGRect(x: x, y: y, width: 1, height: 1))
                }
            }
        }
        cache[name] = image
        return image
    }
}

/// Colours of one world.
struct WorldTheme {
    let sky: UInt32
    let grass: UInt32
    let darkGrass: UInt32
    let soil: UInt32
    let darkSoil: UInt32
    let farHill: UInt32
    let nearHill: UInt32
    /// Dark enough for white text on top.
    let accent: UInt32
    let isNight: Bool

    init(_ world: World) {
        (sky, grass, darkGrass, soil, darkSoil) = switch world {
        case .basics: (0x7CC8FF, 0x58C84A, 0x2F9438, 0xB8743C, 0x8A5230)
        case .variables: (0x9BE3D0, 0x34B36B, 0x1D7F4C, 0x9A6B4A, 0x6F4A34)
        case .decisions: (0xFFD79A, 0xA9BE3C, 0x768A24, 0xE0A860, 0xBA8040)
        case .loops: (0x86DCF0, 0x25B59A, 0x14806E, 0xE6CC8C, 0xC4A562)
        case .final: (0x5B52A0, 0x4FA86A, 0x2F7549, 0x6A6280, 0x4A4460)
        }
        (farHill, nearHill, accent) = switch world {
        case .basics: (0xA8E0C0, 0x7FCF8E, 0x1F7A36)
        case .variables: (0x76CBB8, 0x4FB596, 0x0F6B52)
        case .decisions: (0xF2BC78, 0xDFA055, 0x9C4A0B)
        case .loops: (0x5FBFD6, 0x3AA7BC, 0x0B6375)
        case .final: (0x6E64AE, 0x49408A, 0x4A3F94)
        }
        isNight = world == .final
    }
}

/// Pixel art scaled up without blurring.
struct PixelImage: View {
    let image: UIImage
    let height: CGFloat

    var body: some View {
        Image(uiImage: image)
            .interpolation(.none)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(height: height)
            .accessibilityHidden(true)
    }
}
