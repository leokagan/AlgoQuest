import SpriteKit
import SwiftUI

struct PlayView: View {
    @Binding var path: [AppRoute]
    @State private var model: PlayModel
    @State private var scene: PlatformScene
    @State private var selectedTool: BlockType?
    @State private var editedBlock: FlowchartBlock?
    @State private var voice = RobotVoice()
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
        Group {
            if verticalSize == .compact { phoneLayout } else { padLayout }
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 8)
        .background(Color(.systemGroupedBackground))
        .overlay { winOverlay }
        .navigationTitle("\(model.level.id). \(model.level.title)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
        .sheet(item: $editedBlock) { block in
            BlockEditorView(
                block: block,
                variables: model.document.variableNames,
                onSave: { changed in model.edit { $0.update(changed) } },
                onDelete: { model.edit { $0.remove(block.id) } }
            )
        }
        .onAppear {
            model.onWorldEvent = { [scene] in scene.handle($0) }
            scene.handle(.reset(coins: model.level.cases[0].outputs.count))
            speak()
        }
        .onDisappear {
            model.stop()
            voice.stop()
        }
        .onChange(of: model.speech) { speak() }
        .onChange(of: isVoiceOn) { isVoiceOn ? speak() : voice.stop() }
    }

    // MARK: Layouts

    /// Teacher on top, toolbox left, workspace right, world below.
    private var padLayout: some View {
        VStack(spacing: 10) {
            teacher
            HStack(spacing: 10) {
                ToolboxView(tools: model.level.tools, selection: $selectedTool)
                workspace
            }
            worldView.frame(height: 200)
        }
    }

    /// Phones are short, so the teacher and the world share the right side.
    private var phoneLayout: some View {
        HStack(spacing: 8) {
            ToolboxView(tools: model.level.tools, selection: $selectedTool)
            workspace
            VStack(spacing: 8) {
                ScrollView { teacher }
                worldView.frame(height: 120)
            }
            .frame(width: 250)
        }
    }

    private var workspace: some View {
        WorkspaceView(model: model, selectedTool: $selectedTool, editedBlock: $editedBlock)
    }

    private var teacher: some View {
        HStack(alignment: .top, spacing: 12) {
            RobotFace(mood: mood, size: verticalSize == .compact ? 52 : 84)
                .reacting(to: model.speech, mood: mood)
            VStack(alignment: .leading, spacing: 8) {
                // On a phone, feedback goes first so a long question cannot push it out of sight.
                if feedbackFirst { speechText }
                Text(model.level.question)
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
        .pixelPanel()
    }

    private var feedbackFirst: Bool {
        verticalSize == .compact && model.speech != model.level.lesson
    }

    private var speechText: some View {
        Text(model.speech)
            .font(.system(verticalSize == .compact ? .footnote : .body, design: .rounded))
            .foregroundStyle(feedbackFirst || model.speech != model.level.lesson ? .primary : .secondary)
            .accessibilityIdentifier("speech")
    }

    private var worldView: some View {
        SpriteView(scene: scene)
            .pixelPanel(.clear)
            .accessibilityLabel("Game world")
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

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button("Voice", systemImage: isVoiceOn ? "speaker.wave.2.fill" : "speaker.slash.fill") { isVoiceOn.toggle() }
            Button("Undo", systemImage: "arrow.uturn.backward") { model.undo() }
                .disabled(!model.canUndo || !model.canEdit)
            Button("Redo", systemImage: "arrow.uturn.forward") { model.redo() }
                .disabled(!model.canRedo || !model.canEdit)
            Button("Hint", systemImage: "lightbulb.fill") { model.showHint() }
                .disabled(!model.canEdit)
            Button("Step", systemImage: "forward.frame.fill") { model.step() }
                .disabled(model.phase == .running)
            if model.phase == .running || model.phase == .paused {
                Button("Stop", systemImage: "stop.fill") { model.stop() }
            }
            Button("Run", systemImage: "play.fill") { model.run() }
                .disabled(model.phase == .running)
        }
    }

    private func speak() {
        if isVoiceOn { voice.speak(model.speech) }
    }

    // MARK: Winning

    @ViewBuilder
    private var winOverlay: some View {
        if case .won(let stars) = model.phase {
            ZStack {
                Color.black.opacity(0.35).ignoresSafeArea()
                VStack(spacing: 14) {
                    RobotFace(mood: .happy, size: 72)
                    Text("Great job!").font(.system(.title, design: .monospaced, weight: .heavy))
                    StarsView(count: stars, font: .largeTitle, popDelay: 1.4)
                    HStack {
                        Button("Map") { path = [.map] }
                            .buttonStyle(PixelButtonStyle(fill: Color(.systemGray5), text: .primary))
                        Button { goOn() } label: {
                            Text(LevelCatalog.next(after: model.level) == nil ? "Finish" : "Next level")
                                .frame(minWidth: 170, minHeight: 34)
                        }
                        .buttonStyle(PixelButtonStyle(fill: Color(hex: 0xC2410C)))
                    }
                }
                .padding(28)
                .pixelPanel(Color(.systemBackground))
                Confetti(delay: 1.2).ignoresSafeArea()
            }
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
