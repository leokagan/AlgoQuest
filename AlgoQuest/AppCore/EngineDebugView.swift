import SwiftUI

/// Temporary: shows the engine working until the real editor exists.
struct EngineDebugView: View {
    @State private var model = EngineDebugModel()

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            blockList
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    robot
                    scoreStepper
                }
                HStack(spacing: 12) {
                    panel("Variables", lines: variableLines, identifier: "variables")
                    panel("Output", lines: outputLines, identifier: "output")
                }
                controls
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 8)
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Engine Debug")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var blockList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 6) {
                    ForEach(model.graph.blocks) { block in
                        row(for: block)
                    }
                }
                .padding(4)
            }
            .onChange(of: model.activeBlockID) { _, id in
                // Unwrap first: an optional id never matches a row.
                guard let target = id ?? model.graph.blocks.first?.id else { return }
                withAnimation { proxy.scrollTo(target, anchor: .center) }
            }
        }
    }

    private func row(for block: FlowchartBlock) -> some View {
        let isActive = block.id == model.activeBlockID
        let wasExecuted = model.executedBlockIDs.contains(block.id)
        return HStack {
            Text(block.debugText)
                .font(.system(.body, design: .monospaced))
            Spacer(minLength: 4)
            if wasExecuted {
                Image(systemName: isActive ? "arrowtriangle.left.fill" : "checkmark")
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .foregroundStyle(isActive ? Color.white : Color.primary)
        .background(
            isActive ? Color.accentColor : Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 12)
        )
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isActive ? .isSelected : [])
        .accessibilityIdentifier("block-\(block.debugText)")
    }

    private var robot: some View {
        let (symbol, badge, color, label): (String, String, Color, String) = switch model.robotMood {
        case .waiting: ("figure.stand", "ellipsis.circle.fill", .secondary, "Robot is waiting")
        case .celebrating: ("figure.dance", "star.circle.fill", .green, "Robot is celebrating")
        case .confused: ("figure.stand", "questionmark.circle.fill", .orange, "Robot is confused")
        }
        return Image(systemName: symbol)
            .font(.system(size: 56))
            .overlay(alignment: .topTrailing) {
                Image(systemName: badge).font(.title2).offset(x: 22)
            }
            .foregroundStyle(color)
            .symbolEffect(.bounce, value: model.robotMood)
            .frame(maxWidth: .infinity, minHeight: 84)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityIdentifier("robot")
    }

    private var scoreStepper: some View {
        VStack(spacing: 4) {
            Text("Starting score: \(model.startingScore)")
                .font(.headline)
            Stepper("Starting score", value: $model.startingScore, in: 0...20)
                .labelsHidden()
        }
        .frame(maxWidth: .infinity)
    }

    private var controls: some View {
        HStack(spacing: 12) {
            Button { model.run() } label: {
                Label("Run", systemImage: "play.fill").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            Button { model.step() } label: {
                Label("Step", systemImage: "forward.frame.fill").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .disabled(model.isFinished)
            Button { model.reset() } label: {
                Label("Reset", systemImage: "arrow.counterclockwise").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .controlSize(.large)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    private var variableLines: [String] {
        model.variables.sorted { $0.key < $1.key }.map { "\($0.key) = \($0.value.displayText)" }
    }

    private var outputLines: [String] {
        model.output + (model.errorMessage.map { ["⚠️ \($0)"] } ?? [])
    }

    private func panel(_ title: LocalizedStringKey, lines: [String], identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            ScrollView {
                Text(lines.isEmpty ? "–" : lines.joined(separator: "\n"))
                    .font(.system(.body, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier(identifier)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}

private extension FlowchartBlock {
    /// Covers the blocks used by `scoreExample`; others show their type.
    var debugText: String {
        switch type {
        case .declare: "DECLARE \(variableName ?? "?"): \(dataType?.rawValue.capitalized ?? "?")"
        case .assignment: "\(variableName ?? "?") = \(expression ?? "?")"
        case .ifBlock: "IF \(condition ?? "?")"
        case .write: "WRITE \(expression ?? "?")"
        default: type.rawValue.uppercased()
        }
    }
}

#Preview(traits: .landscapeLeft) {
    NavigationStack { EngineDebugView() }
}
