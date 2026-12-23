import Foundation
import Observation

/// Temporary: drives the debug screen until the real editor exists.
@MainActor
@Observable
final class EngineDebugModel {
    enum RobotMood {
        case waiting, celebrating, confused
    }

    var startingScore = 10 {
        didSet { if startingScore != oldValue { reset() } }
    }
    private(set) var graph = AlgorithmGraph.scoreExample
    /// The block that ran in the latest step.
    private(set) var activeBlockID: UUID?
    private(set) var executedBlockIDs: Set<UUID> = []
    private(set) var variables: [String: Value] = [:]
    private(set) var output: [String] = []
    private(set) var isFinished = false
    private(set) var errorMessage: String?
    @ObservationIgnored private var interpreter: Interpreter?

    /// Depends only on what the interpreter wrote.
    var robotMood: RobotMood {
        switch output.last {
        case "You win!": .celebrating
        case "Try again!": .confused
        default: .waiting
        }
    }

    func step() {
        guard !isFinished else { return }
        do {
            var running = try interpreter ?? Interpreter(graph: graph)
            defer { interpreter = running }
            guard let result = try running.step() else { return }
            activeBlockID = result.blockID
            executedBlockIDs.insert(result.blockID)
            variables = result.variables
            output += result.newOutput
            isFinished = result.isFinished
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Runs what is left, or starts over if the algorithm has already finished.
    func run() {
        if isFinished { reset() }
        repeat { step() } while !isFinished && errorMessage == nil
    }

    func reset() {
        graph = .scoreExample
        if let index = graph.blocks.firstIndex(where: { $0.type == .assignment }) {
            graph.blocks[index].expression = String(startingScore)
        }
        interpreter = nil
        activeBlockID = nil
        executedBlockIDs = []
        variables = [:]
        output = []
        isFinished = false
        errorMessage = nil
    }
}
