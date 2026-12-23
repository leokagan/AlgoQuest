import SpriteKit
import SwiftUI

struct PlayView: View {
    @Binding var path: [AppRoute]
    @State private var model: PlayModel
    @State private var scene: PlatformScene
    @State private var drag = BlockDragSession()
    @State private var editedBlock: FlowchartBlock?
    @State private var voice = RobotVoice()
    @State private var speaking: Task<Void, Never>?
    @State private var showsClip = false
    @AppStorage(RobotVoice.enabledKey) private var isVoiceOn = true
    @Environment(\.verticalSizeClass) private var verticalSize

    init(level: Level, progress: ProgressStore, path: Binding<[AppRoute]>) {
        _path = path
        _model = State(initialValue: PlayModel(level: level, progress: progress))
        _scene = State(initialValue: PlatformScene(
            world: level.world, reduceMotion: UIAccessibility.isReduceMotionEnabled
        ))
    }

    var body: some View {
        VStack(spacing: 3) {
            topBar
            if verticalSize == .compact { phoneLayout } else { padLayout }
        }
        .background(Color(hex: PixelArt.ink))
        .overlay { winOverlay }
        .overlay { DragGhost(session: drag) }
        .sensoryFeedback(.impact, trigger: drag.lifts)
        .sensoryFeedback(.selection, trigger: drag.target) { _, new in new != nil }
        .sensoryFeedback(.warning, trigger: drag.isOverTrash) { _, new in new }
        .navigationTitle("\(model.level.number). \(model.level.title)")
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $editedBlock) { block in
            BlockEditorView(
                block: block,
                variables: model.document.variableNames,
                onSave: { changed in model.edit { $0.update(changed) } },
                onDelete: { model.edit { $0.remove(block.id) } }
            )
        }
        .onAppear {
            drag.onDrop = { drop($0) }
            model.onWorldEvent = { [scene] in scene.handle($0) }
            scene.handle(.reset(coins: model.level.cases[0].outputs.count))
            speak()
        }
        .onDisappear {
            drag.reset()
            // The closure holds this view, and with it the session: without this every level leaks.
            drag.onDrop = nil
            model.stop()
            silence()
        }
        .onChange(of: model.spokenLines) { speak() }
        // Undo or Redo with a second finger must not leave a drag aimed at the old chart.
        .onChange(of: model.document) { drag.reset() }
        .musicJingles(for: model.phase)
        .conceptClip(for: model.level, isPresented: $showsClip)
        .onChange(of: showsClip) { showsClip ? silence() : speak() }
        .onChange(of: isVoiceOn) { isVoiceOn ? speak() : silence() }
    }

    // MARK: Layouts

    /// Teacher on top, toolbox left, workspace right, world below. Everything reaches the edges.
    private var padLayout: some View {
        GeometryReader { area in
            VStack(spacing: 3) {
                teacher.background(Color(.secondarySystemGroupedBackground))
                HStack(spacing: 3) {
                    toolbox
                    workspace
                }
                worldView.frame(height: area.size.height * 0.35)
            }
        }
    }

    /// Phones are short, so the teacher and the world share the right side.
    private var phoneLayout: some View {
        HStack(spacing: 3) {
            toolbox
            workspace
            VStack(spacing: 3) {
                ScrollView { teacher }
                    .scrollBounceBehavior(.basedOnSize)
                    .background(Color(.secondarySystemGroupedBackground))
                worldView.frame(height: 150)
            }
            .frame(width: 270)
        }
    }

    private var toolbox: some View {
        ToolboxView(model: model, session: drag, editedBlock: $editedBlock)
    }

    private var workspace: some View {
        WorkspaceView(model: model, session: drag, editedBlock: $editedBlock)
    }

    private func drop(_ action: DropAction) {
        switch action {
        case .add(let type, let slot): editedBlock = model.add(type, at: slot)
        case .move(let id, let slot): model.edit { $0.move(id, to: slot) }
        case .delete(let id): model.edit { $0.remove(id) }
        }
    }

    private var teacher: some View {
        HStack(alignment: .top, spacing: 12) {
            RobotFace(mood: mood, size: verticalSize == .compact ? 52 : 84)
                .reacting(to: model.speech, mood: mood)
            VStack(alignment: .leading, spacing: 8) {
                // On a phone, feedback goes first so a long question cannot push it out of sight.
                if feedbackFirst { speechText }
                Text(model.level.question.keepingSumsTogether)
                    .font(.system(verticalSize == .compact ? .subheadline : .title2, design: .rounded, weight: .heavy))
                    .accessibilityIdentifier("question")
                if !model.inputs.isEmpty {
                    Label("Input: \(model.inputs.joined(separator: ", "))", systemImage: "tray.and.arrow.down.fill")
                        .font(.system(.subheadline, design: .monospaced, weight: .bold))
                }
                if !feedbackFirst { speechText }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(verticalSize == .compact ? 8 : 12)
    }

    private var feedbackFirst: Bool {
        verticalSize == .compact && model.speech != model.level.lesson
    }

    private var speechText: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let opener = model.opener {
                Text(opener).fontWeight(.bold)
            }
            Text(model.speech.keepingSumsTogether)
                .accessibilityIdentifier("speech")
        }
            .font(.system(verticalSize == .compact ? .subheadline : .body, design: .rounded))
            .foregroundStyle(.primary)
    }

    private var worldView: some View {
        GeometryReader { area in
            SpriteView(scene: scene, preferredFramesPerSecond: 30)
                .accessibilityLabel("Game world")
                .ignoresSafeArea(edges: [.horizontal, .bottom])
                .onChange(of: area.safeAreaInsets.trailing, initial: true) { _, inset in scene.trailingInset = inset }
        }
        .overlay(alignment: .topLeading) {
            if !model.variables.isEmpty {
                badge(model.variables.sorted { $0.key < $1.key }
                    .map { "\($0.key) = \($0.value.displayText)" }.joined(separator: "   "))
                    .accessibilityIdentifier("variables")
            }
        }
    }

    private func badge(_ text: String) -> some View {
        Text(text)
            .font(.system(.footnote, design: .monospaced).bold())
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .foregroundStyle(Color(hex: 0x7CFFB2))
            .background(Color(hex: PixelArt.ink), in: PixelBox(step: 2))
            .padding(8)
    }

    private var mood: PixelArt.Face {
        switch model.phase {
        case .won: .happy
        case .failed: .puzzled
        case .editing, .running, .paused: .calm
        }
    }

    // MARK: Controls

    private var topBar: some View {
        GameBar(title: "\(model.level.number). \(model.level.title)", world: model.level.world) {
            Button("Voice", systemImage: isVoiceOn ? "speaker.wave.2.fill" : "speaker.slash.fill") { isVoiceOn.toggle() }
            Button("Undo", systemImage: "arrow.uturn.backward") { model.undo() }
                .disabled(!model.canUndo || !model.canEdit)
            Button("Redo", systemImage: "arrow.uturn.forward") { model.redo() }
                .disabled(!model.canRedo || !model.canEdit)
            Button("Show me", systemImage: "play.rectangle.fill") { showsClip = true }
                .disabled(!model.canEdit)
            Button("Hint", systemImage: "lightbulb.fill") { model.showHint() }
                .disabled(!model.canEdit)
            Button("Step", systemImage: "forward.frame.fill") { model.step() }
                .disabled(model.phase == .running)
            if model.phase == .running || model.phase == .paused {
                Button("Stop", systemImage: "stop.fill") { model.stop() }
            }
            Button { model.run() } label: {
                Label("Run", systemImage: "play.fill").labelStyle(.titleAndIcon).padding(.horizontal, 14)
            }
            .buttonStyle(BarButtonStyle(fill: Color(hex: 0xC2410C), text: .white))
            .disabled(model.phase == .running)
        }
    }

    private func speak() {
        speaking?.cancel()
        guard !showsClip else { return }
        let lines = model.spokenLines
        guard isVoiceOn else {
            AccessibilityNotification.Announcement(lines.joined(separator: " ")).post()
            return
        }
        speaking = Task {
            for (index, line) in lines.enumerated() {
                // The voice does not report when it is done, so the pause follows the length of the line.
                if index > 0 { try? await Task.sleep(for: .seconds(0.6 + Double(lines[index - 1].count) * 0.075)) }
                if Task.isCancelled { return }
                voice.speak(line)
            }
        }
    }

    private func silence() {
        speaking?.cancel()
        voice.stop()
    }

    // MARK: Winning

    @ViewBuilder
    private var winOverlay: some View {
        if case .won(let stars) = model.phase {
            WinView(
                world: model.level.world,
                stars: stars,
                line: model.level.winLine,
                pieces: model.foundPieces,
                nextTitle: LevelCatalog.next(after: model.level) == nil ? "Finish" : "Next level",
                onMap: { path = [.map] },
                onNext: goOn
            )
            // Let the robot reach the door first.
            .transition(.opacity.animation(.easeIn.delay(1.2)))
        }
    }

    private func goOn() {
        if let next = LevelCatalog.next(after: model.level) {
            path = [.map, .level(next)]
        } else {
            path = [.map, .ending]
        }
    }
}

extension String {
    /// For showing only: a line never breaks inside a sum such as "5 + 3".
    /// Speech keeps the original string, because voice clips are found by their exact text.
    var keepingSumsTogether: String {
        replacing(#/ (==|!=|>=|<=|\+|-|\*|/|%|=|>|<) /#) { "\u{00A0}\($0.1)\u{00A0}" }
    }
}
