import Foundation

enum Concept: String, CaseIterable, Sendable {
    case output, order, math, variable, input, ifPath, compare, andOr, forLoop, whileLoop, total
}

/// Which clip belongs to which level, by the level's stable id.
enum ConceptMap {
    static let byLevel: [Int: Concept] = [
        1: .output, 2: .order, 14: .order, 3: .math,
        4: .variable, 5: .input, 15: .input, 6: .math,
        7: .ifPath, 16: .andOr, 8: .compare, 9: .ifPath, 17: .andOr,
        10: .forLoop, 11: .whileLoop, 12: .total, 18: .total, 19: .whileLoop,
        20: .total, 13: .ifPath
    ]

    /// Whether the world's intro has already acted out this idea.
    static func introCovers(_ concept: Concept, in world: World) -> Bool {
        switch world {
        case .basics: [.output, .order].contains(concept)
        case .variables: [.variable, .input].contains(concept)
        case .decisions: concept == .ifPath
        case .loops: [.forLoop, .whileLoop].contains(concept)
        case .final: false
        }
    }
}

/// One moment of a clip: the block that just ran and what it changed.
struct ClipFrame {
    let activeID: UUID
    let variables: [(name: String, value: String)]
    let output: [String]
    /// The answer of an If or a loop.
    let answer: Bool?
    let sentence: String

    /// Long enough to say the sentence.
    var seconds: Double { max(1.5, Double(sentence.split(separator: " ").count) * 0.35 + 0.5) }
}

/// A tiny example program, explained while the real interpreter runs it.
struct ConceptClip {
    let concept: Concept
    let title: String
    let nodes: [FlowNode]
    var inputs: [String] = []
    let outputs: [String]
    /// One entry for each block that runs. `nil` runs the block without stopping on it.
    let sentences: [String?]
    var document = FlowDocument()

    init(_ concept: Concept, _ title: String, _ nodes: [FlowNode], inputs: [String] = [], outputs: [String], sentences: [String?]) {
        self.concept = concept
        self.title = title
        self.nodes = nodes
        self.inputs = inputs
        self.outputs = outputs
        self.sentences = sentences
        document.nodes = nodes
    }

    /// The frames, with the whole output of the run.
    func run() throws -> (frames: [ClipFrame], output: [String], steps: Int) {
        let graph = document.graph
        var interpreter = try Interpreter(graph: graph, input: QueuedInputProvider(inputs))
        var results: [StepResult] = []
        while let result = try interpreter.step() { results.append(result) }

        var frames: [ClipFrame] = []
        var names: [String] = []
        var output: [String] = []
        for (index, result) in results.enumerated() {
            output += result.newOutput
            names += result.variables.keys.filter { !names.contains($0) }.sorted()
            guard index < sentences.count, let sentence = sentences[index] else { continue }
            var answer: Bool?
            if index + 1 < results.count {
                let kind = graph.connections.first {
                    $0.from == result.blockID && $0.to == results[index + 1].blockID
                }?.kind
                if kind == .ifTrue || kind == .loopBody { answer = true }
                if kind == .ifFalse || kind == .loopExit { answer = false }
            }
            frames.append(ClipFrame(
                activeID: result.blockID,
                variables: names.compactMap { name in result.variables[name].map { (name, $0.displayText) } },
                output: output,
                answer: answer,
                sentence: sentence
            ))
        }
        return (frames, output, results.count)
    }
}
