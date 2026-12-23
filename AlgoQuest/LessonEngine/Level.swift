struct TestCase: Hashable, Sendable {
    var inputs: [String] = []
    let outputs: [String]
}

struct Level: Identifiable, Hashable, Sendable {
    /// Saved stars use this, so it never changes. The order comes from `LevelCatalog.levels`.
    let id: Int
    let world: World
    let title: String
    /// What the robot teaches before the challenge.
    let lesson: String
    let question: String
    let hints: [String]
    /// Blocks offered in the toolbox.
    let tools: [BlockType]
    /// Blocks the solution must use, so the idea of the level cannot be skipped.
    var required: [BlockType] = []
    /// A flowchart to fix or finish. Empty when the player starts from nothing.
    var starter: [FlowNode] = []
    /// The first case is played on screen. The others make sure the algorithm works for any input.
    let cases: [TestCase]

    var winLine: String { LevelCatalog.winLines[id] ?? "" }
}

enum World: Int, CaseIterable, Identifiable, Sendable {
    case basics = 1, variables, decisions, loops, final

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .basics: "Green Hills"
        case .variables: "Variable Valley"
        case .decisions: "Decision Desert"
        case .loops: "Loop Lagoon"
        case .final: "Star Castle"
        }
    }

    var topic: String {
        switch self {
        case .basics: "Output and order"
        case .variables: "Declare, Assignment, Input"
        case .decisions: "If"
        case .loops: "For and While"
        case .final: "Everything together"
        }
    }
}
