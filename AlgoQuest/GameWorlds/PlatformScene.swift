import SpriteKit
import SwiftUI

/// The platform world. It only reacts to `WorldEvent`s from the running algorithm.
final class PlatformScene: SKScene {
    private let world: World
    private let reduceMotion: Bool
    private var coinCount = 1
    private var collected = 0
    private var hasWon = false
    /// The part on the right that the screen's corners or camera may cover.
    var trailingInset: CGFloat = 0 {
        didSet { if trailingInset != oldValue { rebuild() } }
    }

    private let scenery = SKNode()
    /// Distant hills, which slide as the robot moves.
    private let farLayer = SKNode()
    private let nearLayer = SKNode()
    /// The origin is between the feet.
    private let robot = SKNode()
    private let robotSprite = SKSpriteNode()
    private var coins: [SKSpriteNode] = []
    private var door = SKSpriteNode()
    private var bubble: SKNode?
    private var idleFrames = 0
    private var clues = 0
    /// Signs for If, loops and Input.
    private let reactions = SKNode()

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
        reactions.zPosition = 11
        addChild(reactions)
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

    // MARK: Resting

    /// Nothing is redrawn while nothing moves, which saves the battery while the child thinks.
    func wake() {
        idleFrames = 0
        view?.isPaused = false
    }

    override func didMove(to view: SKView) {
        super.didMove(to: view)
        wake()
    }

    override func didFinishUpdate() {
        super.didFinishUpdate()
        keepBubbleOnScreen()
        func moves(_ node: SKNode) -> Bool { node.hasActions() || node.children.contains(where: moves) }
        idleFrames = moves(self) ? 0 : idleFrames + 1
        // A few still frames first, so the last change is on screen.
        if idleFrames > 2 { view?.isPaused = true }
    }

    func handle(_ event: WorldEvent) {
        wake()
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
        case .decide(let answer):
            showSign(answer ? "True!" : "False!", name: "decision", x: playWidth * 0.5)
        case .lap(let count):
            showSign("Again!", name: "loop", x: playWidth * 0.8, dots: count)
        case .loopDone:
            showSign("Loop done!", name: "loop", x: playWidth * 0.8)
        case .receive(let value):
            receive(value)
        case .fail:
            say(["Hmm!", "A clue!", "Let's look!"][clues % 3])
            clues += 1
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
    private var playWidth: CGFloat { size.width - trailingInset }
    private var unit: CGFloat { min(size.height * 0.24, 96) }

    private func platformPosition(_ index: Int) -> CGPoint {
        let left = playWidth * 0.2, right = playWidth * 0.78
        let share = coinCount == 1 ? 0.5 : CGFloat(index) / CGFloat(coinCount - 1)
        return CGPoint(x: left + (right - left) * share, y: ground + unit * (index.isMultiple(of: 2) ? 0.45 : 0.9))
    }

    private var startPosition: CGPoint { CGPoint(x: playWidth * 0.07, y: ground) }
    private var doorPosition: CGPoint { CGPoint(x: playWidth * 0.91, y: ground) }

    private func rebuild() {
        guard size.width > 0, size.height > 0 else { return }
        let theme = WorldTheme(world)
        backgroundColor = UIColor(Color(hex: theme.sky))
        scenery.removeAllChildren()
        reactions.removeAllChildren()
        buildSky(theme)
        bubble?.removeFromParent()
        coins = []

        for (x, y, scale) in [(0.15, 0.84, 0.5), (0.45, 0.92, 0.35), (0.74, 0.82, 0.45)] {
            add(PixelArt.cloud, height: unit * scale, at: CGPoint(x: size.width * x, y: size.height * y))
                .alpha = theme.isNight ? 0.35 : 0.9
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
            coins.append(coin)
        }

        highlightNextCoin()
        door = add(PixelArt.door(isOpen: hasWon), height: unit * 1.45, at: doorPosition)

        robot.removeAllActions()
        robot.zRotation = 0
        robotSprite.size = CGSize(width: unit * 0.75 * 1.1, height: unit * 1.1)
        showRobot(hasWon ? .happy : .calm)
        robot.position = hasWon ? doorPosition : collected == 0 ? startPosition : platformPosition(collected - 1)
        wake()
    }

    private func buildSky(_ theme: WorldTheme) {
        if theme.isNight {
            for index in 0..<20 {
                let star = SKSpriteNode(color: UIColor(Color(hex: 0xFFF3B0)), size: CGSize(width: 3, height: 3))
                star.position = CGPoint(
                    x: size.width * CGFloat((index * 37) % 101) / 101,
                    y: size.height * (0.5 + CGFloat((index * 53) % 67) / 140)
                )
                scenery.addChild(star)
            }
        }
        for (layer, color, height, phase) in [
            (farLayer, theme.farHill, size.height * 0.42, 0.6), (nearLayer, theme.nearHill, size.height * 0.26, 3.4)
        ] {
            layer.removeAllActions()
            layer.removeAllChildren()
            layer.position = .zero
            // Wider than the scene, so sliding never shows an edge.
            let rect = CGRect(x: 0, y: 0, width: size.width + 64, height: height)
            var flip = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: ground + height)
            guard let path = PixelHills(phase: phase, step: 6).path(in: rect).cgPath.copy(using: &flip) else { continue }
            let hills = SKShapeNode(path: path)
            hills.fillColor = UIColor(Color(hex: color))
            hills.lineWidth = 0
            layer.addChild(hills)
            scenery.addChild(layer)
        }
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
        // `PixelArt` keeps every image, so each one needs only one texture.
        let key = ObjectIdentifier(image)
        if let cached = textures[key] { return cached }
        let texture = SKTexture(image: image)
        texture.filteringMode = .nearest
        textures[key] = texture
        return texture
    }

    private static var textures: [ObjectIdentifier: SKTexture] = [:]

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
        scrollHills(to: platformPosition(index).x)
        coins[index].removeAction(forKey: "next")
        highlightNextCoin()
        if !reduceMotion { sparkle(at: coins[index].position) }
        robot.run(jumpAndLand(at: platformPosition(index), face: .calm))
        coins[index].run(.sequence([
            .wait(forDuration: reduceMotion ? 0 : 0.3),
            .group([.moveBy(x: 0, y: unit * 0.6, duration: 0.2), .fadeOut(withDuration: 0.2)])
        ]))
    }

    private func celebrate() {
        hasWon = true
        door.texture = Self.texture(PixelArt.door(isOpen: true))
        scrollHills(to: doorPosition.x)
        let hop = SKAction.sequence([
            .moveBy(x: 0, y: unit * 0.4, duration: 0.15), .moveBy(x: 0, y: -unit * 0.4, duration: 0.15)
        ])
        robot.run(.sequence([jumpAndLand(at: doorPosition, face: .happy), reduceMotion ? .wait(forDuration: 0) : .repeat(hop, count: 3)]))
        guard !reduceMotion else { return }
        door.run(.sequence([.scale(to: 1.2, duration: 0.2), .scale(to: 1, duration: 0.2)]))
        rainConfetti()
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

    /// Only the coin to get next moves, so the eye goes there. It spins a few times, then the scene rests.
    private func highlightNextCoin() {
        guard !reduceMotion, coins.indices.contains(collected) else { return }
        let frames = PixelArt.coin.map(Self.texture)
        coins[collected].run(.repeat(.sequence([
            .animate(with: [frames[1], frames[2], frames[1], frames[0]], timePerFrame: 0.12), .wait(forDuration: 1.6)
        ]), count: 3), withKey: "next")
    }

    private func scrollHills(to x: CGFloat) {
        guard !reduceMotion, size.width > 0 else { return }
        let share = x / size.width
        farLayer.run(.moveTo(x: -share * 24, duration: 0.4))
        nearLayer.run(.moveTo(x: -share * 56, duration: 0.4))
    }

    /// A "+1" and four squares where a coin was taken.
    private func sparkle(at point: CGPoint) {
        let text = SKLabelNode(text: "+1")
        text.fontName = "Menlo-Bold"
        text.fontSize = max(unit * 0.36, 14)
        text.fontColor = UIColor(Color(hex: PixelArt.ink))
        text.position = CGPoint(x: point.x, y: point.y + unit * 0.4)
        text.zPosition = 11
        text.alpha = 0
        scenery.addChild(text)
        text.run(.sequence([
            .wait(forDuration: 0.3), .fadeIn(withDuration: 0.05),
            .moveBy(x: 0, y: unit * 0.5, duration: 0.4), .fadeOut(withDuration: 0.15), .removeFromParent()
        ]))
        for (x, y) in [(-1.0, 0.0), (1, 0), (0, 1), (0, -1)] {
            let dot = SKSpriteNode(color: UIColor(Color(hex: 0xFFF3B0)), size: CGSize(width: 5, height: 5))
            dot.position = CGPoint(x: point.x, y: point.y + unit * 0.2)
            dot.zPosition = 11
            dot.alpha = 0
            scenery.addChild(dot)
            dot.run(.sequence([
                .wait(forDuration: 0.3), .fadeIn(withDuration: 0),
                .group([.moveBy(x: x * unit * 0.6, y: y * unit * 0.6, duration: 0.3), .fadeOut(withDuration: 0.3)]),
                .removeFromParent()
            ]))
        }
    }

    private func rainConfetti() {
        let colors: [UInt32] = [0xFFD23F, 0xF0524F, 0x7CFFB2, 0x5AB0FF, 0xF4F4F4]
        for index in 0..<30 {
            let piece = SKSpriteNode(color: UIColor(Color(hex: colors[index % 5])), size: CGSize(width: 5, height: 7))
            piece.position = CGPoint(x: size.width * CGFloat((index * 41) % 97) / 97, y: size.height + CGFloat(index % 6) * 12)
            piece.zPosition = 12
            scenery.addChild(piece)
            piece.run(.sequence([
                .group([
                    .moveTo(y: ground, duration: 1.2 + Double(index % 5) * 0.2),
                    .rotate(byAngle: CGFloat(index % 7), duration: 1.6)
                ]),
                .removeFromParent()
            ]))
        }
    }

    /// A sign near the top. A new one with the same name takes the old one's place.
    private func showSign(_ text: String, name: String, x: CGFloat, dots: Int = 0) {
        reactions.childNode(withName: name)?.removeFromParent()
        let sign = tag(text)
        sign.name = name
        sign.position = CGPoint(x: x, y: size.height - sign.frame.height / 2 - 4)
        // One dot for each round so far.
        let shown = min(dots, 10)
        for index in 0..<shown {
            let dot = SKSpriteNode(color: UIColor(Color(hex: PixelArt.ink)), size: CGSize(width: 6, height: 6))
            dot.position = CGPoint(x: (CGFloat(index) - CGFloat(shown - 1) / 2) * 9, y: -sign.frame.height / 2 - 7)
            sign.addChild(dot)
        }
        reactions.addChild(sign)
        if !reduceMotion {
            sign.setScale(0.6)
            sign.run(.scale(to: 1, duration: 0.15))
        }
        sign.run(.sequence([.wait(forDuration: 1.2), .removeFromParent()]))
    }

    /// The value falls into Bolt, who then says he has it.
    private func receive(_ value: String) {
        guard !reduceMotion else { return say("Got it!") }
        let drop = tag(String(value.prefix(12)))
        // Near the left edge a long value would be cut off.
        let x = max(robot.position.x, drop.frame.width / 2 + 2)
        drop.position = CGPoint(x: x, y: size.height)
        reactions.addChild(drop)
        drop.run(.sequence([
            .group([
                .move(to: CGPoint(x: x, y: robot.position.y + unit * 0.6), duration: 0.3),
                .sequence([.wait(forDuration: 0.2), .scale(to: 0.3, duration: 0.1)])
            ]),
            .run { [weak self] in self?.say("Got it!") },
            .removeFromParent()
        ]))
    }

    /// A white box with a few words.
    private func tag(_ text: String) -> SKShapeNode {
        let label = SKLabelNode(text: text)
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
        return box
    }

    /// The bubble sits over Bolt, but moves aside where the edge of the screen would cut it off.
    private func keepBubbleOnScreen() {
        guard let bubble else { return }
        let half = bubble.frame.width / 2 + 2
        bubble.position.x = min(max(robot.position.x, half), max(half, size.width - half)) - robot.position.x
    }

    private func say(_ text: String) {
        bubble?.removeFromParent()
        let box = tag(String(text.prefix(24)))
        box.position = CGPoint(x: 0, y: unit * 1.35)
        box.name = "bubble"
        robot.addChild(box)
        bubble = box
        keepBubbleOnScreen()
        box.run(.sequence([.wait(forDuration: 1.6), .fadeOut(withDuration: 0.3), .removeFromParent()]))
    }
}
