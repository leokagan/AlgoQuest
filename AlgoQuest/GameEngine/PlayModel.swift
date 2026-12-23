import Foundation
import Observation

/// One level: editing the flowchart, running it and judging the result.
@MainActor
@Observable
final class PlayModel {
    enum Phase: Equatable {
        case editing, running, paused, failed
        case won(stars: Int)
    }

    /// Fixed speech, listed here so that it gets a recorded clip.
    nonisolated static let startLine = "Here I go!"
    nonisolated static let winLine = "Yes! Your algorithm works!"
    nonisolated static let emptyLine = "My algorithm is empty! Add a block between Start and End."
    nonisolated static func missingLine(_ missing: Int) -> String {
        "I reached End, but \(missing) output\(missing == 1 ? " is" : "s are") missing."
    }

    let level: Level
    private(set) var document: FlowDocument
    private(set) var phase: Phase = .editing
    private(set) var speech: String
    private(set) var activeBlockID: UUID?
    private(set) var variables: [String: Value] = [:]
    private(set) var output: [String] = []
    private(set) var hintsUsed = 0
    private(set) var canUndo = false
    private(set) var canRedo = false

    @ObservationIgnored var onWorldEvent: ((WorldEvent) -> Void)?
    @ObservationIgnored private let progress: ProgressStore
    @ObservationIgnored private var undoStack: [FlowDocument] = [] { didSet { canUndo = !undoStack.isEmpty } }
    @ObservationIgnored private var redoStack: [FlowDocument] = [] { didSet { canRedo = !redoStack.isEmpty } }
    @ObservationIgnored private var interpreter: Interpreter?
    @ObservationIgnored private var runTask: Task<Void, Never>?

    init(level: Level, progress: ProgressStore) {
        self.level = level
        self.progress = progress
        document = FlowDocument(nodes: level.starter)
        speech = level.lesson
    }

    private var playedCase: TestCase { level.cases[0] }
    var inputs: [String] { playedCase.inputs }

    var canEdit: Bool {
        switch phase {
        case .editing, .failed: true
        case .running, .paused, .won: false
        }
    }

    // MARK: Editing

    func edit(_ change: (inout FlowDocument) -> Void) {
        guard canEdit else { return }
        var changed = document
        change(&changed)
        guard changed != document else { return }
        undoStack.append(document)
        if undoStack.count > 50 { undoStack.removeFirst() }
        redoStack = []
        document = changed
        resetRun()
    }

    /// Adds an empty block and returns it, so its settings can be opened.
    func add(_ type: BlockType, at slot: FlowSlot) -> FlowchartBlock? {
        guard canEdit else { return nil }
        var block = FlowchartBlock(type: type)
        if type == .declare { block.dataType = .integer }
        if type == .forLoop { block.forLoop = ForLoopSettings(counter: "", start: "1", end: "") }
        edit { $0.insert(FlowNode(block: block), at: slot) }
        return block
    }

    func undo() {
        guard canEdit, let previous = undoStack.popLast() else { return }
        redoStack.append(document)
        document = previous
        resetRun()
    }

    func redo() {
        guard canEdit, let next = redoStack.popLast() else { return }
        undoStack.append(document)
        document = next
        resetRun()
    }

    func showHint() {
        speech = level.hints[min(hintsUsed, level.hints.count - 1)]
        hintsUsed = min(hintsUsed + 1, level.hints.count)
    }

    // MARK: Running

    func run() {
        guard phase != .running, prepare() else { return }
        phase = .running
        runTask = Task { [weak self] in
            var steps = 0
            while let self, self.phase == .running, !Task.isCancelled {
                self.advance()
                steps += 1
                // Long loops speed up, so nobody waits for them.
                try? await Task.sleep(for: .milliseconds(steps < 40 ? 550 : 120))
            }
        }
    }

    func step() {
        guard phase != .running, prepare() else { return }
        phase = .paused
        advance()
    }

    func stop() {
        speech = level.lesson
        resetRun()
    }

    /// Runs without waiting between blocks.
    func runImmediately() {
        guard prepare() else { return }
        phase = .running
        while phase == .running { advance() }
    }

    private func resetRun() {
        runTask?.cancel()
        runTask = nil
        interpreter = nil
        activeBlockID = nil
        variables = [:]
        output = []
        phase = .editing
        onWorldEvent?(.reset(coins: playedCase.outputs.count))
    }

    /// Starts a new run unless one is paused.
    private func prepare() -> Bool {
        if phase == .paused { return true }
        guard canEdit else { return false }
        resetRun()
        guard !document.nodes.isEmpty else {
            fail(Self.emptyLine)
            return false
        }
        do {
            interpreter = try Interpreter(
                graph: document.graph, input: QueuedInputProvider(playedCase.inputs), stepLimit: LevelChecker.stepLimit
            )
            speech = Self.startLine
            return true
        } catch {
            fail(with: error)
            return false
        }
    }

    private func advance() {
        guard var running = interpreter else { return }
        do {
            guard let result = try running.step() else { return }
            interpreter = running
            activeBlockID = result.blockID
            let changes = result.variables.filter { variables[$0.key] != $0.value }
            variables = result.variables

            for text in result.newOutput {
                let index = output.count
                output.append(text)
                guard index < playedCase.outputs.count else {
                    return fail("Oops, I said “\(text)”, but I should have finished already.")
                }
                guard LevelChecker.matches(text, playedCase.outputs[index]) else {
                    return fail("Hmm, I said “\(text)”. I expected “\(playedCase.outputs[index])”. Let's fix it!")
                }
                onWorldEvent?(.say(text))
                onWorldEvent?(.collectCoin(index))
            }
            if let change = changes.min(by: { $0.key < $1.key }) {
                onWorldEvent?(.say("\(change.key) = \(change.value.displayText)"))
            }
            if result.isFinished { finish() }
        } catch {
            fail(with: error)
        }
    }

    private func finish() {
        let missing = playedCase.outputs.count - output.count
        if missing > 0 {
            fail(Self.missingLine(missing))
        } else if let problem = LevelChecker.problem(in: document.graph, for: level) {
            fail(problem)
        } else {
            let stars = max(1, 3 - hintsUsed)
            progress.record(stars: stars, for: level)
            speech = Self.winLine
            phase = .won(stars: stars)
            onWorldEvent?(.win)
        }
    }

    private func fail(with error: Error) {
        switch error {
        case let error as ExecutionError:
            activeBlockID = error.blockID
        case GraphValidationError.missingConnection(let blockID, _):
            activeBlockID = blockID
        default:
            break
        }
        fail(LevelChecker.message(for: error, inputCount: playedCase.inputs.count))
    }

    private func fail(_ message: String) {
        speech = message
        phase = .failed
        onWorldEvent?(.fail)
    }
}
