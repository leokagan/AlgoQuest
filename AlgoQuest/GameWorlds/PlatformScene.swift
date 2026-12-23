import SpriteKit
import SwiftUI

/// The platform world. It only reacts to `WorldEvent`s from the running algorithm.
final class PlatformScene: SKScene {
    private let world: World
    private let reduceMotion: Bool
    private var coinCount = 1
    private var collected = 0
    private var hasWon = false

    private let scenery = SKNode()
    /// The origin is between the feet.
    private let robot = SKNode()
    private let robotSprite = SKSpriteNode()
    private var coins: [SKSpriteNode] = []
    private var door = SKSpriteNode()
    private var bubble: SKNode?

    init(world: World, reduceMotion: Bool) {
        self.world = world
        self.reduceMotion = reduceMotion
        super.init(size: CGSize(width: 600, height: 180))
        scaleMode = .resizeFill
        addChild(scenery)
        robotSprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        robot.addChild(robotSprite)
        robot.zPosition = 10
        addChild(robot)
        rebuild()
    }

    @available(*, unavailable)
    required init?(coder aDecoder: NSCoder) {
        fatalError("Storyboards are not used")
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        rebuild()
    }

    func handle(_ event: WorldEvent) {
        switch event {
        case .reset(let coins):
            coinCount = max(coins, 1)
            collected = 0
            hasWon = false
            rebuild()
        case .say(let text):
            say(text)
        case .collectCoin(let index):
            collect(index)
        case .fail:
            say("?")
            showRobot(.puzzled)
            robot.run(.sequence([
                .rotate(toAngle: 0.2, duration: 0.1), .rotate(toAngle: -0.2, duration: 0.15),
                .rotate(toAngle: 0.15, duration: 0.15), .rotate(toAngle: 0, duration: 0.1)
            ]))
        case .win:
            celebrate()
        }
    }

    // MARK: Building

    private var ground: CGFloat { size.height * 0.2 }
    private var unit: CGFloat { min(size.height * 0.24, 56) }

    private func platformPosition(_ index: Int) -> CGPoint {
        let left = size.width * 0.2, right = size.width * 0.78
        let share = coinCount == 1 ? 0.5 : CGFloat(index) / CGFloat(coinCount - 1)
        return CGPoint(x: left + (right - left) * share, y: ground + unit * (index.isMultiple(of: 2) ? 0.45 : 0.9))
    }

    private var startPosition: CGPoint { CGPoint(x: size.width * 0.07, y: ground) }
    private var doorPosition: CGPoint { CGPoint(x: size.width * 0.92, y: ground) }

    private func rebuild() {
        guard size.width > 0, size.height > 0 else { return }
        let theme = WorldTheme(world)
        backgroundColor = UIColor(Color(hex: theme.sky))
        scenery.removeAllChildren()
        bubble?.removeFromParent()
        coins = []

        for (x, y, scale) in [(0.15, 0.84, 0.5), (0.45, 0.92, 0.35), (0.74, 0.82, 0.45)] {
            add(PixelArt.cloud, height: unit * scale, at: CGPoint(x: size.width * x, y: size.height * y))
        }
        for (x, scale) in [(0.13, 0.4), (0.5, 0.5), (0.85, 0.35)] {
            add(PixelArt.bush(theme), height: unit * scale, at: CGPoint(x: size.width * x, y: ground))
        }

        // Ground tiles, from the grass edge down.
        var top = ground
        let tile = max(unit * 0.7, 12)
        for x in stride(from: tile / 2, to: size.width + tile, by: tile) {
            add(PixelArt.ground(theme), height: tile, at: CGPoint(x: x, y: top - tile))
        }
        top -= tile
        if top > 0 {
            let soil = SKSpriteNode(color: UIColor(Color(hex: theme.soil)), size: CGSize(width: size.width, height: top + 1))
            soil.anchorPoint = .zero
            scenery.addChild(soil)
        }

        for index in 0..<coinCount {
            let point = platformPosition(index)
            let height = unit * 0.28
            for side in [-0.5, 0.5] {
                add(PixelArt.ground(theme, isPlatform: true), height: height,
                    at: CGPoint(x: point.x + side * height * 16 / 6 * 0.62, y: point.y - height), widthScale: 0.62)
            }
            let coin = add(PixelArt.coin[0], height: unit * 0.42, at: CGPoint(x: point.x, y: point.y + unit * 0.25))
            coin.isHidden = index < collected
            if !reduceMotion {
                let frames = PixelArt.coin.map(Self.texture)
                coin.run(.repeatForever(.animate(with: [frames[0], frames[0], frames[1], frames[2], frames[1]], timePerFrame: 0.14)))
            }
            coins.append(coin)
        }

        door = add(PixelArt.door(isOpen: hasWon), height: unit * 1.45, at: doorPosition)

        robot.removeAllActions()
        robot.zRotation = 0
        robotSprite.size = CGSize(width: unit * 0.75 * 1.1, height: unit * 1.1)
        showRobot(hasWon ? .happy : .calm)
        robot.position = hasWon ? doorPosition : collected == 0 ? startPosition : platformPosition(collected - 1)
    }

    /// Adds a sprite standing on `point`.
    @discardableResult
    private func add(_ image: UIImage, height: CGFloat, at point: CGPoint, widthScale: CGFloat = 1) -> SKSpriteNode {
        let sprite = SKSpriteNode(texture: Self.texture(image))
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        sprite.size = CGSize(width: height * image.size.width / image.size.height * widthScale, height: height)
        sprite.position = point
        scenery.addChild(sprite)
        return sprite
    }

    /// Nearest-neighbour filtering keeps the pixels sharp.
    private static func texture(_ image: UIImage) -> SKTexture {
        let texture = SKTexture(image: image)
        texture.filteringMode = .nearest
        return texture
    }

    private func showRobot(_ face: PixelArt.Face, isJumping: Bool = false) {
        robotSprite.texture = Self.texture(PixelArt.robot(face, isJumping: isJumping))
    }

    /// Jumps, then lands with the given face.
    private func jumpAndLand(at point: CGPoint, face: PixelArt.Face) -> SKAction {
        showRobot(face, isJumping: true)
        return .sequence([jump(to: point), .run { [weak self] in self?.showRobot(face) }])
    }

    // MARK: Reactions

    private func jump(to point: CGPoint) -> SKAction {
        guard !reduceMotion else { return .move(to: point, duration: 0) }
        let start = robot.position
        let path = CGMutablePath()
        path.move(to: start)
        path.addQuadCurve(
            to: point,
            control: CGPoint(x: (start.x + point.x) / 2, y: max(start.y, point.y) + unit * 1.3)
        )
        let move = SKAction.follow(path, asOffset: false, orientToPath: false, duration: 0.4)
        move.timingMode = .easeInEaseOut
        return move
    }

    private func collect(_ index: Int) {
        guard coins.indices.contains(index) else { return }
        collected = index + 1
        robot.run(jumpAndLand(at: platformPosition(index), face: .calm))
        coins[index].run(.sequence([
            .wait(forDuration: reduceMotion ? 0 : 0.3),
            .group([.moveBy(x: 0, y: unit * 0.6, duration: 0.2), .fadeOut(withDuration: 0.2)])
        ]))
    }

    private func celebrate() {
        hasWon = true
        door.texture = Self.texture(PixelArt.door(isOpen: true))
        let hop = SKAction.sequence([
            .moveBy(x: 0, y: unit * 0.4, duration: 0.15), .moveBy(x: 0, y: -unit * 0.4, duration: 0.15)
        ])
        robot.run(.sequence([jumpAndLand(at: doorPosition, face: .happy), reduceMotion ? .wait(forDuration: 0) : .repeat(hop, count: 3)]))
        guard !reduceMotion else { return }
        for index in 0..<10 {
            let star = add(PixelArt.star, height: unit * 0.4, at: CGPoint(x: doorPosition.x, y: ground + unit))
            let angle = CGFloat(index) / 10 * 2 * .pi
            star.run(.sequence([
                .group([
                    .moveBy(x: cos(angle) * unit * 2, y: sin(angle) * unit * 1.5 + unit, duration: 0.8),
                    .fadeOut(withDuration: 0.8)
                ]),
                .removeFromParent()
            ]))
        }
    }

    private func say(_ text: String) {
        bubble?.removeFromParent()
        let label = SKLabelNode(text: String(text.prefix(24)))
        label.fontName = "Menlo-Bold"
        label.fontSize = max(unit * 0.32, 13)
        label.fontColor = .black
        label.verticalAlignmentMode = .center
        let box = SKShapeNode(
            rectOf: CGSize(width: label.frame.width + 18, height: label.fontSize + 12), cornerRadius: 0
        )
        box.fillColor = .white
        box.strokeColor = UIColor(Color(hex: PixelArt.ink))
        box.lineWidth = 3
        box.addChild(label)
        box.position = CGPoint(x: 0, y: unit * 1.35)
        robot.addChild(box)
        bubble = box
        box.run(.sequence([.wait(forDuration: 1.6), .fadeOut(withDuration: 0.3), .removeFromParent()]))
    }
}
