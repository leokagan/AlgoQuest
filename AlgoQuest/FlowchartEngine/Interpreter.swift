import Foundation

struct StepResult: Equatable, Sendable {
    /// The block that just ran.
    let blockID: UUID
    let variables: [String: Value]
    /// Only the output written by this step.
    let newOutput: [String]
    let isFinished: Bool
    /// The arrow the block left through, or `nil` at END.
    let branch: ConnectionKind?
}

/// Runs an `AlgorithmGraph` one block at a time.
struct Interpreter {
    static let defaultStepLimit = 10_000

    private struct ActiveLoop {
        let end: Value
        let step: Value
    }

    private let graph: AlgorithmGraph
    private let operations: [UUID: Operation]
    private let forLoopBodies: [UUID: Set<UUID>]
    private let stepLimit: Int
    private var input: any InputProvider

    private var store = VariableStore()
    private var activeLoops: [UUID: ActiveLoop] = [:]
    private var stepCount = 0
    /// The block that ran before the current one.
    private var previousBlockID: UUID?

    /// The block that will run next, or `nil` when the algorithm has finished.
    private(set) var currentBlockID: UUID?
    private(set) var output: [String] = []
    var variables: [String: Value] { store.values }

    /// Throws `GraphValidationError` for a broken graph, or `ExecutionError` for a broken block.
    init(
        graph: AlgorithmGraph,
        input: any InputProvider = QueuedInputProvider(),
        stepLimit: Int = Interpreter.defaultStepLimit
    ) throws {
        try graph.validate()

        var operations: [UUID: Operation] = [:]
        var forLoopBodies: [UUID: Set<UUID>] = [:]
        for block in graph.blocks {
            operations[block.id] = try Operation(block)
            if block.type == .forLoop { forLoopBodies[block.id] = graph.loopBodyIDs(of: block.id) }
        }

        self.graph = graph
        self.operations = operations
        self.forLoopBodies = forLoopBodies
        self.input = input
        self.stepLimit = stepLimit
        currentBlockID = graph.blocks.first { $0.type == .start }?.id
    }

    /// Runs to the end and returns everything that was written.
    @discardableResult
    mutating func run() throws -> [String] {
        while try step() != nil {}
        return output
    }

    /// Runs one block. Returns `nil` once the algorithm has finished.
    /// If it throws, the same block runs again on the next call.
    mutating func step() throws -> StepResult? {
        guard let id = currentBlockID, let operation = operations[id] else { return nil }
        guard stepCount < stepLimit else { throw failure(id, .stepLimitReached(stepLimit)) }

        let outputCount = output.count
        let exit = try perform(operation, in: id)
        stepCount += 1
        previousBlockID = id
        currentBlockID = exit.flatMap { kind in
            graph.nextBlock(after: id, via: kind)?.id
                // The last block of a loop body leaves through loopReturn.
                ?? (kind == .normal ? graph.nextBlock(after: id, via: .loopReturn)?.id : nil)
        }

        return StepResult(
            blockID: id,
            variables: store.values,
            newOutput: Array(output[outputCount...]),
            isFinished: currentBlockID == nil,
            branch: exit
        )
    }

    /// Runs the block and returns the connection to follow, or `nil` at END.
    private mutating func perform(_ operation: Operation, in id: UUID) throws -> ConnectionKind? {
        switch operation {
        case .start:
            return .normal
        case .end:
            return nil
        case .declare(let name, let type):
            try store.declare(name, as: type, by: id)
            return .normal
        case .assign(let name, let expression):
            try store.assign(evaluate(expression, in: id), to: name, by: id)
            return .normal
        case .branch(let condition):
            return try isTrue(condition, in: id) ? .ifTrue : .ifFalse
        case .whileLoop(let condition):
            return try isTrue(condition, in: id) ? .loopBody : .loopExit
        case .forLoop(let counter, let start, let end, let step):
            return try performForLoop(id, counter: counter, start: start, end: end, step: step)
        case .read(let name):
            try read(name, in: id)
            return .normal
        case .write(let expression):
            output.append(try evaluate(expression, in: id).displayText)
            return .normal
        }
    }

    /// START, END and STEP are evaluated once, when the loop is entered. END is included.
    private mutating func performForLoop(
        _ id: UUID, counter: String,
        start: ParsedExpression, end: ParsedExpression, step: ParsedExpression
    ) throws -> ConnectionKind {
        let cameFromBody = previousBlockID.map { $0 == id || forLoopBodies[id, default: []].contains($0) } ?? false

        let loop: ActiveLoop
        if cameFromBody, let active = activeLoops[id], let value = store.values[counter] {
            loop = active
            try store.assign(calculate(.add, value, loop.step, in: id), to: counter, by: id)
        } else {
            let first = try evaluate(start, in: id)
            loop = ActiveLoop(end: try evaluate(end, in: id), step: try evaluate(step, in: id))
            guard first.doubleValue != nil, loop.end.doubleValue != nil, let stepSize = loop.step.doubleValue else {
                throw failure(id, .loopNeedsNumbers)
            }
            guard stepSize != 0 else { throw failure(id, .loopStepIsZero) }

            // A counter that was not declared is created by the loop.
            if store.values[counter] == nil {
                let isReal = first.type == .real || loop.step.type == .real
                try store.declare(counter, as: isReal ? .real : .integer, by: id)
            }
            try store.assign(first, to: counter, by: id)
            activeLoops[id] = loop
        }

        guard let value = store.values[counter], let stepSize = loop.step.doubleValue else {
            throw failure(id, .loopNeedsNumbers)
        }
        let isInRange = try calculate(stepSize > 0 ? .lessOrEqual : .greaterOrEqual, value, loop.end, in: id)
        if isInRange == .boolean(true) { return .loopBody }
        activeLoops[id] = nil
        return .loopExit
    }

    private mutating func read(_ name: String, in id: UUID) throws {
        guard let type = store.values[name]?.type else {
            throw failure(id, .expression(.undefinedVariable(name)))
        }
        guard let text = input.nextInput(for: name, type: type) else {
            throw failure(id, .inputNeeded(variable: name))
        }
        guard let value = Self.parseInput(text, as: type) else {
            throw failure(id, .invalidInput(text, expected: type))
        }
        try store.assign(value, to: name, by: id)
    }

    private static func parseInput(_ text: String, as type: DataType) -> Value? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch type {
        case .string:
            return .string(text)
        case .integer:
            return Int(trimmed).map(Value.integer)
        case .real:
            // Accept a decimal comma, as many keyboards type one.
            guard let number = Double(trimmed.replacingOccurrences(of: ",", with: ".")), number.isFinite else {
                return nil
            }
            return .real(number)
        case .boolean:
            return ["true": .boolean(true), "false": .boolean(false)][trimmed.lowercased()]
        }
    }

    private func isTrue(_ condition: ParsedExpression, in id: UUID) throws -> Bool {
        let value = try evaluate(condition, in: id)
        guard case .boolean(let answer) = value else { throw failure(id, .conditionNotBoolean(value.type)) }
        return answer
    }

    private func evaluate(_ expression: ParsedExpression, in id: UUID) throws -> Value {
        do {
            return try expression.evaluate(with: store.values)
        } catch let error as ExpressionError {
            throw failure(id, .expression(error))
        }
    }

    private func calculate(_ op: BinaryOperator, _ left: Value, _ right: Value, in id: UUID) throws -> Value {
        do {
            return try op.apply(left, right)
        } catch let error as ExpressionError {
            throw failure(id, .expression(error))
        }
    }

    private func failure(_ id: UUID, _ reason: ExecutionError.Reason) -> ExecutionError {
        ExecutionError(blockID: id, reason: reason)
    }
}
