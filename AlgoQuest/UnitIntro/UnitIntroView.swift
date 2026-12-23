import SwiftUI

/// Bolt explains a world's topic. The child drags the page to move on.
struct UnitIntroView: View {
    let world: World
    let onDone: () -> Void

    @State private var pager: IntroPager
    @State private var beat = 0
    @State private var dragOffset = CGSize.zero
    @State private var voice = RobotVoice()
    @AppStorage(RobotVoice.enabledKey) private var isVoiceOn = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(world: World, onDone: @escaping () -> Void) {
        self.world = world
        self.onDone = onDone
        _pager = State(initialValue: IntroPager(world: world))
    }

    var body: some View {
        VStack(spacing: 0) {
            GameBar(title: world.title, world: world) {
                Button("Voice", systemImage: isVoiceOn ? "speaker.wave.2.fill" : "speaker.slash.fill") { isVoiceOn.toggle() }
                Button { finish() } label: { Text("Skip").padding(.horizontal, 8) }
                    .accessibilityIdentifier("skip-intro")
            }
            GeometryReader { area in
                VStack(spacing: 6) {
                    speech.frame(maxHeight: area.size.height * 0.38)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 6)
                    footer
                    stage
                }
                .padding(.top, 6)
            }
        }
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 30).onEnded { value in
            switch IntroPager.swipe(for: value.translation) {
            case .forward: forward()
            case .back: back()
            case nil: break
            }
        })
        .background(Color(hex: WorldTheme(world).sky))
        .navigationTitle(world.title)
        .toolbar(.hidden, for: .navigationBar)
        .task(id: pager.index) {
            speak()
            beat = 0
            while beat < 8 {
                try? await Task.sleep(for: .seconds(0.8))
                if Task.isCancelled { return }
                withAnimation(.easeInOut(duration: 0.6)) { beat += 1 }
            }
        }
        .onChange(of: isVoiceOn) { isVoiceOn ? speak() : voice.stop() }
        .onDisappear { voice.stop() }
    }

    private var stage: some View {
        let size = IntroScript.canvas
        return GeometryReader { area in
            let scale = min(area.size.width / size.width, area.size.height / size.height)
            ZStack {
                // With Reduce Motion each beat is a new picture that fades in, so nothing moves.
                IntroStage(world: world, act: pager.scene.act, beat: beat, isSolved: pager.isSolved)
                    .id(reduceMotion ? "\(pager.index)-\(beat)" : "\(pager.index)")
                    .transition(.opacity)
                if let drag = pager.scene.drag, !pager.isSolved {
                    dragItem(drag, scale: scale)
                }
            }
            .frame(width: size.width, height: size.height)
            .scaleEffect(scale)
            .position(x: area.size.width / 2, y: area.size.height - size.height * scale / 2)
            // The ground spans the whole screen, under the picture.
            .background(alignment: .bottom) {
                PixelGround(world: world, height: 30 * scale).ignoresSafeArea(edges: .horizontal)
            }
        }
        .ignoresSafeArea(edges: .bottom)
    }

    private func dragItem(_ drag: IntroDrag, scale: CGFloat) -> some View {
        IntroDragItem(world: world, item: drag.item)
            .contentShape(Rectangle().inset(by: -14))
            .offset(dragOffset)
            .position(drag.home)
            .highPriorityGesture(
                DragGesture(coordinateSpace: .global)
                    .onChanged { value in
                        dragOffset = CGSize(width: value.translation.width / scale, height: value.translation.height / scale)
                    }
                    .onEnded { _ in
                        drop(at: CGPoint(x: drag.home.x + dragOffset.width, y: drag.home.y + dragOffset.height))
                    }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Drag item")
            .accessibilityAction(named: drag.actionName) { drop(at: drag.target) }
    }

    private var speech: some View {
        let text = Text(pager.scene.text)
            .font(.title3.bold())
            .multilineTextAlignment(.center)
            .padding(10)
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier("intro-text")
        return ViewThatFits(in: .vertical) {
            text
            ScrollView { text }
        }
        .pixelPanel()
        .accessibilityAction(named: "Next") { forward() }
        .accessibilityAction(named: "Back") { back() }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                ForEach(pager.scenes.indices, id: \.self) { index in
                    PixelBox(step: 2)
                        .fill(index == pager.index ? Color.accentColor : Color(.systemGray3))
                        .frame(width: 12, height: 12)
                }
                Label(pager.isLast ? "Swipe to play" : "Swipe to go on", systemImage: "hand.draw.fill")
                    .font(.footnote.bold())
                    .foregroundStyle(.primary)
                    .padding(.leading, 8)
            }
            .padding(10)
            // A panel, because the sky behind can be light or dark.
            .pixelPanel()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Scene \(pager.index + 1) of \(pager.scenes.count)")
            .accessibilityAction(named: "Next") { forward() }
            .accessibilityAction(named: "Back") { back() }
            Button { forward() } label: {
                Text(pager.isLast ? "Play" : "Next").frame(minWidth: 60, minHeight: 22)
            }
            .buttonStyle(PixelButtonStyle(fill: Color(hex: 0xC2410C)))
            .accessibilityIdentifier("next-intro")
        }
    }

    private func drop(at point: CGPoint) {
        withAnimation(reduceMotion ? nil : .spring(duration: 0.4)) {
            _ = pager.drop(at: point)
            dragOffset = .zero
        }
    }

    private func forward() {
        dragOffset = .zero
        var next = pager
        if next.forward() {
            withAnimation { show(next) }
        } else {
            finish()
        }
    }

    private func back() {
        dragOffset = .zero
        var previous = pager
        previous.back()
        withAnimation { show(previous) }
    }

    /// The beat restarts together with the scene, so no frame of the new scene looks finished.
    private func show(_ new: IntroPager) {
        if new.index != pager.index { beat = 0 }
        pager = new
    }

    private func finish() {
        voice.stop()
        SeenIntros().insert(world)
        onDone()
    }

    private func speak() {
        if isVoiceOn { voice.speak(pager.scene.text) }
    }
}

#Preview {
    NavigationStack { UnitIntroView(world: .decisions) {} }
}
