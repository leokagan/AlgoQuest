import SwiftUI

struct LevelMapView: View {
    let progress: ProgressStore
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { area in
            ScrollView {
                ScrollViewReader { proxy in
                    ScrollView(.horizontal) {
                        HStack(spacing: 0) {
                            ForEach(World.allCases) { world in
                                region(world, height: area.size.height)
                            }
                        }
                    }
                    .task {
                        // Wait for the first layout, or there is nothing to scroll to yet.
                        try? await Task.sleep(for: .milliseconds(100))
                        if let level = progress.currentLevel { proxy.scrollTo("tile-\(level.id)", anchor: .center) }
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Adventure Map")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if progress.hasFinishedGame {
                NavigationLink("Ending", value: AppRoute.ending)
            }
        }
    }

    /// One world: its sign, its stretch of the trail and its land.
    private func region(_ world: World, height: CGFloat) -> some View {
        let theme = WorldTheme(world)
        return VStack(spacing: 14) {
            sign(world)
            HStack(alignment: .top, spacing: 8) {
                ForEach(LevelCatalog.levels(in: world)) { level in
                    card(level)
                        .padding(.top, level.id.isMultiple(of: 2) ? drop : 0)
                        .id("tile-\(level.id)")
                }
            }
            .padding(.horizontal, 12)
            .backgroundPreferenceValue(NodeCenters.self) { anchors in
                GeometryReader { area in trail(anchors.map { area[$0] }, width: area.size.width) }
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 10)
        .padding(.bottom, 24)
        .frame(minHeight: height)
        .background(alignment: .bottom) {
            ZStack(alignment: .bottom) {
                Color(hex: theme.sky)
                PixelHills(phase: CGFloat(world.rawValue)).fill(Color(hex: theme.farHill)).frame(height: height * 0.3)
                PixelGround(world: world, height: 40)
            }
            .accessibilityHidden(true)
        }
    }

    private var drop: CGFloat { 40 }

    private func sign(_ world: World) -> some View {
        VStack(spacing: 2) {
            Text(world.title).font(.system(.headline, design: .monospaced, weight: .heavy))
                .accessibilityAddTraits(.isHeader)
            Text(world.topic).font(.caption.bold())
        }
        .foregroundStyle(.white)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(Color(hex: WorldTheme(world).accent), in: PixelBox(step: 3))
        .padding(.horizontal, 8)
    }

    /// The dotted road between the levels, running off both edges into the next world.
    private func trail(_ centers: [CGPoint], width: CGFloat) -> some View {
        let points = centers.sorted { $0.x < $1.x }
        let edge = (points.map(\.y).min() ?? 0) + drop / 2
        let road = Path { path in
            path.addLines([CGPoint(x: 0, y: edge)] + points + [CGPoint(x: width, y: edge)])
        }
        return ZStack {
            road.stroke(Color(hex: PixelArt.ink).opacity(0.35), style: StrokeStyle(lineWidth: 10, lineJoin: .round))
            road.stroke(Color(hex: 0xFFF3B0), style: StrokeStyle(lineWidth: 4, dash: [8, 8]))
        }
        .accessibilityHidden(true)
    }

    private func card(_ level: Level) -> some View {
        let isUnlocked = progress.isUnlocked(level)
        let isCurrent = progress.currentLevel == level
        return NavigationLink(value: AppRoute.level(level)) {
            HStack {
                VStack(spacing: 6) {
                    Group {
                        if isUnlocked {
                            Text("\(level.id)")
                                .font(.system(isCurrent ? .title : .title3, design: .monospaced, weight: .heavy))
                        } else {
                            Image(systemName: "lock.fill").font(.title3)
                        }
                    }
                    .foregroundStyle(.white)
                    .frame(width: isCurrent ? 72 : 54, height: isCurrent ? 72 : 54)
                    .background(nodeColor(level), in: PixelBox())
                    .overlay {
                        PixelBox().strokeBorder(
                            isCurrent ? Color(hex: 0xFFD23F) : Color(hex: PixelArt.ink), lineWidth: isCurrent ? 6 : 2
                        )
                    }
                    .frame(width: 72, height: 72)
                    .anchorPreference(key: NodeCenters.self, value: .center) { [$0] }
                    .overlay(alignment: .topTrailing) {
                        if isCurrent {
                            RobotFace(mood: .happy, size: 50)
                                .drifting(by: 5, duration: 1, vertical: true)
                                .offset(x: 30, y: -8)
                        }
                    }
                    VStack(spacing: 3) {
                        Text(level.title).font(.footnote.bold()).multilineTextAlignment(.center)
                            .foregroundStyle(Color.primary)
                        if isUnlocked { StarsView(count: progress.stars[level.id] ?? 0) }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity)
                    .environment(\.colorScheme, isCurrent ? .light : colorScheme)
                    .background(
                        isCurrent ? Color(hex: 0xFFD23F) : Color(.systemBackground).opacity(isUnlocked ? 0.95 : 0.85),
                        in: PixelBox(step: 3)
                    )
                }
            }
            .frame(width: 112)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isUnlocked)
        .accessibilityIdentifier("level-\(level.id)")
    }

    private func nodeColor(_ level: Level) -> Color {
        guard progress.isUnlocked(level) else { return Color(hex: 0x7C808C) }
        return Color(hex: progress.stars[level.id] == nil ? 0xC2410C : WorldTheme(level.world).accent)
    }
}

private struct NodeCenters: PreferenceKey {
    static let defaultValue: [Anchor<CGPoint>] = []

    static func reduce(value: inout [Anchor<CGPoint>], nextValue: () -> [Anchor<CGPoint>]) {
        value += nextValue()
    }
}
