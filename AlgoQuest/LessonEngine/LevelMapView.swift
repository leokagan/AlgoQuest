import SwiftUI

struct LevelMapView: View {
    let progress: ProgressStore

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 14) {
                    ForEach(World.allCases) { world in
                        column(world).id(world)
                    }
                }
                .padding()
            }
            .onAppear {
                if let world = progress.currentLevel?.world { proxy.scrollTo(world, anchor: .center) }
            }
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

    private func column(_ world: World) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                worldBanner(world)
                Text(world.title).font(.system(.title3, design: .monospaced, weight: .heavy))
                Text(world.topic).font(.subheadline).foregroundStyle(.secondary)
                if let first = LevelCatalog.levels(in: world).first, progress.isUnlocked(first) {
                    NavigationLink(value: AppRoute.intro(world)) {
                        Label("Watch intro", systemImage: "play.rectangle.fill").font(.subheadline.bold())
                    }
                    .accessibilityIdentifier("intro-\(world.rawValue)")
                }
                ForEach(LevelCatalog.levels(in: world)) { level in
                    card(level)
                }
            }
            .padding(14)
        }
        .frame(width: 250)
        .pixelPanel()
    }

    private func worldBanner(_ world: World) -> some View {
        let theme = WorldTheme(world)
        return HStack(alignment: .bottom, spacing: 0) {
            ForEach(0..<9, id: \.self) { _ in PixelImage(image: PixelArt.ground(theme), height: 26) }
        }
        .frame(maxWidth: .infinity, minHeight: 70, alignment: .bottom)
        .background(Color(hex: theme.sky))
        .overlay(alignment: .bottom) {
            HStack(alignment: .bottom, spacing: 18) {
                PixelImage(image: PixelArt.bush(theme), height: 14)
                PixelImage(image: progress.currentLevel?.world == world ? PixelArt.robot(.happy) : PixelArt.coin[0],
                           height: progress.currentLevel?.world == world ? 40 : 20)
                PixelImage(image: PixelArt.bush(theme), height: 18)
            }
            .padding(.bottom, 25)
        }
        .clipShape(PixelBox(step: 3))
    }

    private func card(_ level: Level) -> some View {
        let isUnlocked = progress.isUnlocked(level)
        let isCurrent = progress.currentLevel == level
        return NavigationLink(value: AppRoute.level(level)) {
            HStack {
                Text("\(level.number)")
                    .font(.headline)
                    .frame(width: 32, height: 32)
                    .foregroundStyle(.white)
                    .background(isUnlocked ? Color.accentColor : Color(.systemGray3), in: PixelBox(step: 3))
                VStack(alignment: .leading, spacing: 3) {
                    Text(level.title).font(.subheadline.bold()).multilineTextAlignment(.leading)
                    if isUnlocked { StarsView(count: progress.stars[level.id] ?? 0) }
                }
                Spacer(minLength: 0)
                if !isUnlocked { Image(systemName: "lock.fill").foregroundStyle(.secondary) }
            }
            .padding(10)
            .frame(minHeight: 56)
            .pixelPanel(Color(.systemBackground), border: isCurrent ? .accentColor : Color(.systemGray4))
        }
        .buttonStyle(.plain)
        .disabled(!isUnlocked)
        .accessibilityIdentifier("level-\(level.id)")
    }
}
