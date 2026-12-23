import SwiftUI

/// The picture for one intro scene. It changes with `beat`, which counts from 0 to 8.
struct IntroStage: View {
    let world: World
    let act: IntroAct
    let beat: Int
    let isSolved: Bool

    var body: some View {
        ZStack {
            ground
            switch act {
            case .hello: hello
            case .runBlocks: runBlocks
            case .addWrite: addWrite
            case .order: order
            case .declare: declare
            case .assign: assign
            case .reassign: reassign
            case .input: input
            case .question: question
            case .truePath: truePath
            case .falsePath: falsePath
            case .round: round
            case .forLoop: forLoop
            case .whileLoop: whileLoop
            case .repeatWrite: repeatWrite
            case .castle: castle
            case .together: together
            case .openDoor: openDoor
            }
        }
        .frame(width: IntroScript.canvas.width, height: IntroScript.canvas.height)
    }

    // MARK: Basics

    @ViewBuilder
    private var hello: some View {
        bolt(x: beat == 0 ? -30 : min(60 + CGFloat(beat) * 55, 220), y: 158, walking: beat > 0 && beat < 3)
        ForEach(0..<3) { step in
            tag("Step \(step + 1)")
                .position(x: 120 + CGFloat(step) * 100, y: 60)
                .opacity(beat > step + 2 ? 1 : 0)
        }
    }

    @ViewBuilder
    private var runBlocks: some View {
        let active = min(beat / 2, 3)
        flow([.make(.start), .write("Hello"), .write("Bye"), .make(.end)], x: 220, active: active)
        bolt(x: 110, y: rows[active] + 6)
        if active >= 1 { tag(active == 1 ? "Hello" : "Hello  Bye").position(x: 350, y: 90) }
    }

    @ViewBuilder
    private var addWrite: some View {
        block(.make(.start)).position(x: 250, y: 50)
        arrow.position(x: 250, y: 75)
        if isSolved {
            block(.write("Hello"), active: true).position(x: 250, y: 100)
            tag("Hello").position(x: 370, y: 100)
        } else {
            slot.position(x: 250, y: 100)
        }
        arrow.position(x: 250, y: 125)
        block(.make(.end)).position(x: 250, y: 150)
        bolt(x: 380, y: 158, face: isSolved ? .happy : .calm)
    }

    @ViewBuilder
    private var order: some View {
        let swapped = beat >= 5
        block(.write("Hop")).position(x: 200, y: swapped ? 115 : 65)
        block(.write("Run")).position(x: 200, y: swapped ? 65 : 115)
        arrow.position(x: 200, y: 90)
        tag(swapped ? "Run, then Hop" : "Hop, then Run").position(x: 340, y: 90)
        bolt(x: 90, y: 158)
    }

    // MARK: Variables

    @ViewBuilder
    private var declare: some View {
        block(.declare("score"), active: beat >= 1).position(x: 150, y: 60)
        variableBox("score", value: "")
            .opacity(beat >= 2 ? 1 : 0)
            .position(x: 300, y: beat >= 2 ? 130 : 40)
        bolt(x: 90, y: 158)
    }

    @ViewBuilder
    private var assign: some View {
        block(.assign("score", "5"), active: isSolved).position(x: 300, y: 50)
        variableBox("score", value: isSolved ? "5" : "").position(x: 300, y: 130)
        bolt(x: 60, y: 158, face: isSolved ? .happy : .calm)
    }

    @ViewBuilder
    private var reassign: some View {
        block(.assign("score", "9"), active: beat >= 2).position(x: 150, y: 50)
        variableBox("score", value: beat >= 4 ? "9" : "5").position(x: 300, y: 130)
        valueChip("9").position(x: beat >= 2 ? 300 : 150, y: beat >= 2 ? 120 : 90).opacity(beat < 4 ? 1 : 0)
        valueChip("5").position(x: beat >= 4 ? 390 : 300, y: beat >= 4 ? 170 : 130).opacity(beat == 3 || beat == 4 ? 0.5 : 0)
        bolt(x: 90, y: 158, face: beat >= 4 ? .happy : .calm)
    }

    @ViewBuilder
    private var input: some View {
        block(.read("age"), active: beat >= 1).position(x: 220, y: 50)
        variableBox("age", value: beat >= 5 ? "10" : "").position(x: 330, y: 130)
        bolt(x: 90, y: 158)
        if beat >= 1 && beat < 3 { tag("How old are you?").position(x: 110, y: 100) }
        valueChip("10").position(x: beat >= 4 ? 330 : 200, y: beat >= 4 ? 130 : 110).opacity(beat == 3 || beat == 4 ? 1 : 0)
    }

    // MARK: Decisions

    @ViewBuilder
    private var question: some View {
        fork(active: beat >= 1, highlight: beat < 3 ? nil : beat.isMultiple(of: 2))
        bolt(x: 220, y: 158, face: .puzzled)
    }

    @ViewBuilder
    private var truePath: some View {
        fork(active: true, highlight: isSolved ? true : nil)
        tag("score = 8").position(x: 80, y: 30)
        // Until it is dropped on the path, the drag item is Bolt.
        if isSolved { bolt(x: 370, y: 158, face: .happy) }
    }

    @ViewBuilder
    private var falsePath: some View {
        fork(active: true, highlight: beat >= 2 ? false : nil)
        tag("score = 3").position(x: 80, y: 30)
        bolt(x: beat >= 4 ? 70 : 220, y: 158, walking: beat == 4)
    }

    @ViewBuilder
    private func fork(active: Bool, highlight: Bool?) -> some View {
        Path { path in
            for x in [CGFloat(80), 360] {
                path.move(to: CGPoint(x: 220, y: 60))
                path.addLine(to: CGPoint(x: x, y: 60))
                path.addLine(to: CGPoint(x: x, y: 180))
            }
        }
        .stroke(Color(hex: PixelArt.ink), lineWidth: 3)
        block(.condition(.ifBlock, "score > 5"), active: active, width: 150, height: 56).position(x: 220, y: 60)
        tag("False", isOn: highlight == false).position(x: 80, y: 100)
        tag("True", isOn: highlight == true).position(x: 360, y: 100)
    }

    // MARK: Loops

    @ViewBuilder
    private var round: some View {
        track
        boltOnTrack
        tag("Round \(min(beat / 3 + 1, 3))").position(x: 250, y: 105)
    }

    @ViewBuilder
    private var forLoop: some View {
        let count = min(beat / 3 + 1, 3)
        block(.forLoop, active: true, width: 170, height: 40).position(x: 250, y: 105)
        track
        boltOnTrack
        variableBox("i", value: "\(count)").position(x: 70, y: 110)
    }

    @ViewBuilder
    private var whileLoop: some View {
        let energy = max(3 - beat / 2, 0)
        block(.condition(.whileLoop, "energy > 0"), active: energy > 0, width: 170, height: 40).position(x: 250, y: 105)
        track
        boltOnTrack
        variableBox("energy", value: "\(energy)").position(x: 70, y: 110)
        tag(energy > 0 ? "True" : "False. Stop!", isOn: true).position(x: 380, y: 30)
    }

    @ViewBuilder
    private var repeatWrite: some View {
        track
        if isSolved {
            block(.write("Hop"), active: true).position(x: 250, y: 105)
            tag(String(repeating: "Hop ", count: min(beat / 2 + 1, 3))).position(x: 70, y: 110)
            boltOnTrack
        } else {
            slot.position(x: 250, y: 105)
            bolt(x: 360, y: 158)
        }
    }

    private var track: some View {
        Ellipse()
            .stroke(Color(hex: PixelArt.ink), style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
            .frame(width: 250, height: 130)
            .position(x: 250, y: 105)
    }

    /// Bolt takes three beats for one round. A scene ends where he started.
    private var boltOnTrack: some View {
        let angle = Double(min(beat, 8)) * 2 * .pi / 3 + .pi / 2
        let lap = beat >= 8 ? Double.pi / 2 : angle
        return bolt(x: 250 + 125 * cos(lap), y: 105 + 65 * sin(lap) - 14, face: .happy, walking: !beat.isMultiple(of: 2), size: 48)
    }

    // MARK: Final

    @ViewBuilder
    private var castle: some View {
        castleWalls(isOpen: false)
        bolt(x: beat == 0 ? -30 : min(CGFloat(beat) * 60, 180), y: 158, walking: beat > 0 && beat < 3)
    }

    @ViewBuilder
    private var together: some View {
        let ideas: [FlowchartBlock] = [.write("Hi"), .assign("x", "1"), .condition(.ifBlock, "x > 0"), .forLoop]
        ForEach(ideas.indices, id: \.self) { index in
            let joined = beat > index + 1
            block(ideas[index], active: joined)
                .position(x: joined ? 180 : (index.isMultiple(of: 2) ? 70 : 370),
                          y: joined ? 45 + CGFloat(index) * 40 : 40 + CGFloat(index) * 35)
        }
        bolt(x: 310, y: 158, face: beat >= 5 ? .happy : .calm)
    }

    @ViewBuilder
    private var openDoor: some View {
        castleWalls(isOpen: isSolved)
        bolt(x: 200, y: 158, face: isSolved ? .happy : .calm)
        if isSolved { PixelImage(image: PixelArt.star, height: 44).position(x: 340, y: 40) }
    }

    @ViewBuilder
    private func castleWalls(isOpen: Bool) -> some View {
        let stone = Color(hex: WorldTheme(.final).soil)
        ForEach([CGFloat(285), 395], id: \.self) { x in
            stone.frame(width: 36, height: 130).position(x: x, y: 125)
            PixelImage(image: PixelArt.star, height: 24).position(x: x, y: 45)
        }
        stone.frame(width: 110, height: 100).position(x: 340, y: 140)
        PixelImage(image: PixelArt.door(isOpen: isOpen), height: 76).position(x: 340, y: 152)
    }

    // MARK: Parts

    private let rows: [CGFloat] = [35, 80, 125, 170]

    private var ground: some View {
        HStack(spacing: 0) {
            ForEach(0..<15, id: \.self) { _ in PixelImage(image: PixelArt.ground(WorldTheme(world)), height: 30) }
        }
        .position(x: 220, y: 205)
    }

    private func bolt(x: CGFloat, y: CGFloat, face: PixelArt.Face? = nil, walking: Bool = false, size: CGFloat = 64) -> some View {
        // His mouth moves while he talks.
        let talking: PixelArt.Face = beat < 6 && beat.isMultiple(of: 2) ? .happy : .calm
        return PixelImage(image: PixelArt.robot(face ?? talking, isJumping: walking), height: size)
            .position(x: x, y: y)
    }

    @ViewBuilder
    private func flow(_ blocks: [FlowchartBlock], x: CGFloat, active: Int) -> some View {
        ForEach(blocks.indices, id: \.self) { index in
            block(blocks[index], active: index == active).position(x: x, y: rows[index])
            if index > 0 { arrow.position(x: x, y: rows[index] - 22) }
        }
    }

    private func block(_ block: FlowchartBlock, active: Bool = false, width: CGFloat = 130, height: CGFloat = 32) -> some View {
        BlockShape(block: block, isActive: active).frame(width: width, height: height)
    }

    private var arrow: some View {
        Image(systemName: "arrow.down")
            .font(.system(size: 11, weight: .heavy))
            .foregroundStyle(Color(hex: PixelArt.ink))
    }

    private var slot: some View {
        RoundedRectangle(cornerRadius: 4)
            .stroke(Color(hex: PixelArt.ink), style: StrokeStyle(lineWidth: 3, dash: [6, 4]))
            .frame(width: 134, height: 36)
    }

    private func tag(_ text: String, isOn: Bool = false) -> some View {
        Text(text)
            .font(.system(size: 16, weight: .heavy, design: .monospaced))
            .foregroundStyle(Color(hex: PixelArt.ink))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(isOn ? Color(hex: 0xFFD23F) : .white, in: PixelBox(step: 2))
    }

    private func valueChip(_ value: String) -> some View {
        IntroValueChip(value: value)
    }

    private func variableBox(_ name: String, value: String) -> some View {
        VStack(spacing: 0) {
            Text(name)
                .font(.system(size: 14, weight: .heavy, design: .monospaced))
                .foregroundStyle(.white)
                .frame(width: 84, height: 20)
                .background(Color(hex: PixelArt.ink), in: Rectangle())
            Text(value)
                .font(.system(size: 24, weight: .heavy, design: .monospaced))
                .foregroundStyle(Color(hex: PixelArt.ink))
                .frame(width: 84, height: 44)
                .background(Color(hex: 0xFFF3B0), in: Rectangle())
        }
        .border(Color(hex: PixelArt.ink), width: 3)
    }
}

private struct IntroValueChip: View {
    let value: String

    var body: some View {
        Text(value)
            .font(.system(size: 22, weight: .heavy, design: .monospaced))
            .foregroundStyle(Color(hex: PixelArt.ink))
            .frame(width: 40, height: 40)
            .background(Color(hex: 0xFFD23F), in: Circle())
            .overlay { Circle().stroke(Color(hex: PixelArt.ink), lineWidth: 3) }
    }
}

/// The picture the child drags.
struct IntroDragItem: View {
    let world: World
    let item: IntroDrag.Item

    var body: some View {
        switch item {
        case .value: IntroValueChip(value: "5")
        case .bolt: PixelImage(image: PixelArt.robot(.happy), height: 64)
        case .block:
            BlockShape(block: .write(world == .final ? "Open" : world == .loops ? "Hop" : "Hello"), isActive: true)
                .frame(width: 130, height: 32)
        }
    }
}

private extension FlowchartBlock {
    static func make(_ type: BlockType) -> FlowchartBlock { FlowchartBlock(type: type) }
    static func write(_ words: String) -> FlowchartBlock { FlowchartBlock(type: .write, expression: "\"\(words)\"") }
    static func declare(_ name: String) -> FlowchartBlock { FlowchartBlock(type: .declare, variableName: name, dataType: .integer) }
    static func assign(_ name: String, _ value: String) -> FlowchartBlock {
        FlowchartBlock(type: .assignment, variableName: name, expression: value)
    }
    static func read(_ name: String) -> FlowchartBlock { FlowchartBlock(type: .read, variableName: name) }
    static func condition(_ type: BlockType, _ text: String) -> FlowchartBlock { FlowchartBlock(type: type, condition: text) }
    static var forLoop: FlowchartBlock {
        FlowchartBlock(type: .forLoop, forLoop: ForLoopSettings(counter: "i", start: "1", end: "3"))
    }
}
