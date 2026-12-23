import SwiftUI

/// Settings for one block, like Flowgorithm's edit window.
struct BlockEditorView: View {
    @State var block: FlowchartBlock
    let variables: [String]
    let onSave: (FlowchartBlock) -> Void
    let onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var draggedChip: (chip: String, point: CGPoint)?
    @State private var fieldFrames: [String: CGRect] = [:]
    @State private var chipDrop: ChipDrop?
    @State private var lifts = 0

    private struct ChipDrop: Equatable {
        let field: String
        let chip: String
        let number: Int
    }
    /// Where the typed words go.
    @State private var wordsTarget: Binding<String>?
    @State private var words = ""
    @State private var wordsReplace = false

    /// The chip that asks for text and adds the quote marks itself.
    static let wordsChip = "\" \""
    private static let operators = ["+", "-", "*", "/", "%", ">", "<", ">=", "<=", "=="]
    private static let logic = ["!=", "AND", "OR"]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    fields
                } header: {
                    Text(explanation).textCase(nil).font(.subheadline)
                } footer: {
                    if let problem { Label(problem, systemImage: "lightbulb.fill") }
                }
                Section {
                    Button("Delete block", systemImage: "trash", role: .destructive) {
                        onDelete()
                        dismiss()
                    }
                }
            }
            .navigationTitle(block.type.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        onSave(block)
                        dismiss()
                    }
                }
            }
        }
        .overlay { chipGhost }
        .alert("Type your words", isPresented: Binding(
            get: { wordsTarget != nil }, set: { if !$0 { wordsTarget = nil } }
        )) {
            TextField("Words", text: $words)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button("Add") {
                if let wordsTarget {
                    wordsTarget.wrappedValue = Self.adding(words: words, to: wordsTarget.wrappedValue, replaces: wordsReplace)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("I add the quote marks.")
        }
        .sensoryFeedback(.impact, trigger: lifts)
        .sensoryFeedback(.selection, trigger: targetField) { _, new in new != nil }
        // Swiping the sheet away keeps the changes too.
        .onDisappear { onSave(block) }
    }

    @ViewBuilder
    private var fields: some View {
        switch block.type {
        case .declare:
            field("Variable name", "coins", text($block.variableName))
            Picker("Type", selection: Binding(get: { block.dataType ?? .integer }, set: { block.dataType = $0 })) {
                ForEach(DataType.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
            }
        case .assignment:
            field("Variable", "coins", text($block.variableName), chips: variables, replaces: true)
            field("Value", "10", text($block.expression), chips: [Self.wordsChip] + variables + Self.operators)
        case .read:
            field("Variable", "n", text($block.variableName), chips: variables, replaces: true)
        case .write:
            field("What should I say?", "\"Hello\" or n + 1", text($block.expression), chips: [Self.wordsChip] + variables + Self.operators)
        case .ifBlock, .whileLoop:
            field(
                "Question", "n > 5", text($block.condition),
                chips: [Self.wordsChip] + variables + Self.operators + Self.logic
            )
        case .forLoop:
            let loop = Binding(
                get: { block.forLoop ?? ForLoopSettings(counter: "", start: "1", end: "") },
                set: { block.forLoop = $0 }
            )
            field("Counter", "i", loop.counter)
            field("From", "1", loop.start, chips: variables, replaces: true)
            field("To", "5", loop.end, chips: variables, replaces: true)
            field("Step", "1", loop.step)
        case .start, .end:
            EmptyView()
        }
    }

    private func text(_ binding: Binding<String?>) -> Binding<String> {
        Binding(get: { binding.wrappedValue ?? "" }, set: { binding.wrappedValue = $0 })
    }

    private func field(
        _ title: String, _ example: String, _ text: Binding<String>,
        chips: [String] = [], replaces: Bool = false
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            LabeledContent(title) {
                TextField(title, text: text, prompt: Text(example))
                    .font(.system(.body, design: .monospaced))
                    .multilineTextAlignment(.trailing)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .accessibilityIdentifier("field-\(title)")
            }
            .padding(.vertical, 4)
            .background(Color.accentColor.opacity(targetField == title ? 0.25 : 0), in: RoundedRectangle(cornerRadius: 8))
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { fieldFrames[title] = $0 }
            .onChange(of: chipDrop) { _, drop in
                guard let drop, drop.field == title else { return }
                use(drop.chip, in: text, replaces: replaces)
            }
            if !chips.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(chips, id: \.self) { chip in
                            let tap = { use(chip, in: text, replaces: replaces) }
                            Button(action: tap) {
                                Text(Self.chipTitle(chip)).frame(minWidth: 44, minHeight: 44)
                            }
                                .buttonStyle(.bordered)
                                .font(.system(.body, design: .monospaced))
                                .overlay {
                                    DragHandle(
                                        yields: .horizontal,
                                        onTap: tap,
                                        onBegin: {
                                            draggedChip = (chip, $0)
                                            lifts += 1
                                            return true
                                        },
                                        onMove: { draggedChip?.point = $0 },
                                        onEnd: { dropChip(cancelled: $0) }
                                    )
                                    .accessibilityHidden(true)
                                }
                        }
                    }
                }
            }
        }
    }

    private static func chipTitle(_ chip: String) -> String {
        chip == wordsChip ? "Words" : chip
    }

    private var targetField: String? {
        guard let point = draggedChip?.point else { return nil }
        // The chip is drawn above the finger.
        let spot = CGPoint(x: point.x, y: point.y - 36)
        return fieldFrames.first { $0.value.insetBy(dx: 0, dy: -10).contains(spot) }?.key
    }

    private func dropChip(cancelled: Bool) {
        if !cancelled, let chip = draggedChip?.chip, let field = targetField {
            chipDrop = ChipDrop(field: field, chip: chip, number: lifts)
        }
        draggedChip = nil
    }

    private var chipGhost: some View {
        GeometryReader { area in
            if let draggedChip {
                let origin = area.frame(in: .global).origin
                Text(Self.chipTitle(draggedChip.chip))
                    .font(.system(.title3, design: .monospaced, weight: .bold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color(.systemBackground), in: Capsule())
                    .overlay(Capsule().stroke(Color.accentColor, lineWidth: 2))
                    .shadow(radius: 4)
                    .position(x: draggedChip.point.x - origin.x, y: draggedChip.point.y - 36 - origin.y)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func use(_ chip: String, in text: Binding<String>, replaces: Bool) {
        guard chip == Self.wordsChip else {
            text.wrappedValue = Self.applying(chip, to: text.wrappedValue, replaces: replaces)
            return
        }
        // Words already typed without quote marks are offered back, to be replaced.
        let typed = Self.unquotedWords(in: text.wrappedValue, variables: variables)
        words = typed ?? ""
        wordsReplace = replaces || typed != nil
        wordsTarget = text
    }

    /// The field's text if it is plain words: no quote marks, no sum and not a variable.
    static func unquotedWords(in text: String, variables: [String]) -> String? {
        let text = text.trimmingCharacters(in: .whitespaces)
        let isSum = text.contains { "+-*/%<>=&\"“”„".contains($0) }
            || text.split(separator: " ").contains { logic.contains($0.uppercased()) }
        return !isSum && text.contains(where: \.isLetter) && !variables.contains(text) ? text : nil
    }

    static func adding(words: String, to text: String, replaces: Bool) -> String {
        let clean = words.filter { !"\"“”„\\".contains($0) }
        guard !clean.isEmpty else { return text }
        let start = text.trimmingCharacters(in: .whitespaces)
        return replaces || start.isEmpty ? "\"\(clean)\"" : "\(start) \"\(clean)\""
    }

    /// AND and OR take the place of one that is there. Quoted text is left alone.
    private static func swappingLogic(in text: String, with chip: String) -> String? {
        let pattern = #"\b(?i:AND|OR)\b"#
        var parts = text.components(separatedBy: "\"")
        var found = false
        for index in stride(from: 0, to: parts.count, by: 2)
        where parts[index].range(of: pattern, options: .regularExpression) != nil {
            parts[index] = parts[index].replacingOccurrences(of: pattern, with: chip, options: .regularExpression)
            found = true
        }
        return found ? parts.joined(separator: "\"") : nil
    }

    static func applying(_ chip: String, to text: String, replaces: Bool) -> String {
        if replaces { return chip }
        if chip == "AND" || chip == "OR", let swapped = swappingLogic(in: text, with: chip) { return swapped }
        let start = text.trimmingCharacters(in: .whitespaces)
        return start.isEmpty ? chip : start + " " + chip + ((operators + logic).contains(chip) ? " " : "")
    }

    /// The same check the interpreter does before running.
    private var problem: String? {
        do {
            _ = try Operation(block)
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    private var explanation: String {
        switch block.type {
        case .declare: "Makes a new variable: a box with a name."
        case .assignment: "Puts a value into a variable."
        case .read: "Asks for a value and keeps it in a variable."
        case .write: "Says something. Text goes in \"quote marks\": tap Words."
        case .ifBlock: "Asks a question. True goes right, False goes left."
        case .whileLoop: "Repeats while the question is True."
        case .forLoop: "Counts, and repeats for each number."
        case .start, .end: ""
        }
    }
}
