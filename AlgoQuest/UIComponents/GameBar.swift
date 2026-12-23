import SwiftUI

/// The top bar of the game screens: back, a title and a few big buttons, edge to edge.
struct GameBar<Actions: View>: View {
    let title: String
    let world: World
    @ViewBuilder let actions: Actions
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack(spacing: 6) {
            Button("Back", systemImage: "chevron.left") { dismiss() }
            Text(title)
                .font(.system(.title3, design: .monospaced, weight: .heavy))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 4)
            actions
        }
        .labelStyle(.iconOnly)
        .buttonStyle(BarButtonStyle())
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(Color(hex: WorldTheme(world).accent))
    }
}

struct BarButtonStyle: ButtonStyle {
    var fill = Color(.systemBackground)
    var text = Color.primary
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.bold())
            .foregroundStyle(text)
            .padding(.horizontal, 6)
            .frame(minWidth: 44, minHeight: 44)
            .background(fill, in: PixelBox(step: 3))
            .opacity(isEnabled ? 1 : 0.4)
            .offset(y: configuration.isPressed ? 2 : 0)
            .contentShape(Rectangle())
    }
}
