import Foundation
import Testing
@testable import AlgoQuest

struct InterpreterTests {
    private func link(_ from: FlowchartBlock, _ to: FlowchartBlock, _ kind: ConnectionKind = .normal) -> FlowchartConnection {
        FlowchartConnection(from: from.id, to: to.id, kind: kind)
    }

    private let start = FlowchartBlock(type: .start)
    private let end = FlowchartBlock(type: .end)

    private func write(_ expression: String) -> FlowchartBlock {
        FlowchartBlock(type: .write, expression: expression)
    }

    private func forLoop(_ counter: String, _ first: String, _ last: String, step: String = "1") -> FlowchartBlock {
        FlowchartBlock(type: .forLoop, forLoop: ForLoopSettings(counter: counter, start: first, end: last, step: step))
    }

    /// START, one loop whose body is a single block, END.
    private func loopGraph(_ loop: FlowchartBlock, body: FlowchartBlock) -> AlgorithmGraph {
        AlgorithmGraph(blocks: [start, loop, body, end], connections: [
            link(start, loop), link(loop, body, .loopBody),
            link(body, loop, .loopReturn), link(loop, end, .loopExit)
        ])
    }

    private func readGraph(_ type: DataType) -> AlgorithmGraph {
        let declare = FlowchartBlock(type: .declare, variableName: "x", dataType: type)
        let read = FlowchartBlock(type: .read, variableName: "x")
        let show = write("x")
        return AlgorithmGraph(blocks: [start, declare, read, show, end], connections: [
            link(start, declare), link(declare, read), link(read, show), link(show, end)
        ])
    }

    // MARK: Branches

    @Test(arguments: [("10", "You win!"), ("3", "Try again!")])
    func scoreExample(score: String, expected: String) throws {
        var graph = AlgorithmGraph.scoreExample
        let index = try #require(graph.blocks.firstIndex { $0.type == .assignment })
        graph.blocks[index].expression = score
        var interpreter = try Interpreter(graph: graph)
        #expect(try interpreter.run() == [expected])
    }

    // MARK: Validation

    @Test func missingEndIsAnError() {
        var graph = AlgorithmGraph.scoreExample
        graph.blocks.removeAll { $0.type == .end }
        #expect(throws: GraphValidationError.noEnd) { try Interpreter(graph: graph) }
    }

    @Test func startCountIsChecked() {
        var graph = AlgorithmGraph.scoreExample
        graph.blocks.append(FlowchartBlock(type: .start))
        #expect(throws: GraphValidationError.multipleStarts) { try graph.validate() }
        graph.blocks.removeAll { $0.type == .start }
        #expect(throws: GraphValidationError.noStart) { try graph.validate() }
    }

    @Test(arguments: [ConnectionKind.ifTrue, .ifFalse])
    func ifNeedsBothBranches(kind: ConnectionKind) throws {
        var graph = AlgorithmGraph.scoreExample
        let ifBlock = try #require(graph.blocks.first { $0.type == .ifBlock })
        graph.connections.removeAll { $0.kind == kind }
        #expect(throws: GraphValidationError.missingConnection(blockID: ifBlock.id, kind: kind)) {
            try graph.validate()
        }
    }

    @Test func missingAndUnreachableConnectionsAreErrors() {
        let graph = AlgorithmGraph(blocks: [start, end], connections: [])
        #expect(throws: GraphValidationError.missingConnection(blockID: start.id, kind: .normal)) {
            try graph.validate()
        }
        let hello = write("1")
        let circle = AlgorithmGraph(
            blocks: [start, hello, end],
            connections: [link(start, hello), link(hello, hello)]
        )
        #expect(throws: GraphValidationError.endNotReachable) { try circle.validate() }
    }

    @Test func badExpressionIsFoundBeforeRunning() {
        let bad = write("2 +")
        let graph = AlgorithmGraph(blocks: [start, bad, end], connections: [link(start, bad), link(bad, end)])
        #expect(throws: ExecutionError(blockID: bad.id, reason: .expression(.unfinished))) {
            try Interpreter(graph: graph)
        }
    }

    // MARK: Loops

    @Test func endlessWhileHitsStepLimit() throws {
        let loop = FlowchartBlock(type: .whileLoop, condition: "1 < 2")
        let graph = loopGraph(loop, body: write("\"again\""))

        var interpreter = try Interpreter(graph: graph, stepLimit: 100)
        let error = #expect(throws: ExecutionError.self) { try interpreter.run() }
        #expect(error?.reason == .stepLimitReached(100))

        var defaultInterpreter = try Interpreter(graph: graph)
        let defaultError = #expect(throws: ExecutionError.self) { try defaultInterpreter.run() }
        #expect(defaultError?.reason == .stepLimitReached(10_000))
    }

    @Test func whileLoopStopsWhenConditionChanges() throws {
        let declare = FlowchartBlock(type: .declare, variableName: "n", dataType: .integer)
        let loop = FlowchartBlock(type: .whileLoop, condition: "n < 3")
        let increase = FlowchartBlock(type: .assignment, variableName: "n", expression: "n + 1")
        let show = write("n")
        let graph = AlgorithmGraph(blocks: [start, declare, loop, increase, show, end], connections: [
            link(start, declare), link(declare, loop), link(loop, increase, .loopBody),
            link(increase, show), link(show, loop, .loopReturn), link(loop, end, .loopExit)
        ])
        var interpreter = try Interpreter(graph: graph)
        #expect(try interpreter.run() == ["1", "2", "3"])
    }

    @Test func forLoopRunsBodyFiveTimes() throws {
        var interpreter = try Interpreter(graph: loopGraph(forLoop("i", "1", "5"), body: write("i")))
        #expect(try interpreter.run() == ["1", "2", "3", "4", "5"])
    }

    @Test func forLoopCountsDownAndCanSkipBody() throws {
        var down = try Interpreter(graph: loopGraph(forLoop("i", "5", "1", step: "-2"), body: write("i")))
        #expect(try down.run() == ["5", "3", "1"])
        var skipped = try Interpreter(graph: loopGraph(forLoop("i", "5", "1"), body: write("i")))
        #expect(try skipped.run() == [])
    }

    @Test func zeroStepIsAnError() throws {
        let loop = forLoop("i", "1", "5", step: "0")
        var interpreter = try Interpreter(graph: loopGraph(loop, body: write("i")))
        #expect(throws: ExecutionError(blockID: loop.id, reason: .loopStepIsZero)) { try interpreter.run() }
    }

    /// The inner loop must restart each time, and its exit leads straight back to the outer loop.
    @Test func nestedForLoops() throws {
        let outer = forLoop("i", "1", "2")
        let inner = forLoop("j", "1", "3")
        let show = write("i * 10 + j")
        let graph = AlgorithmGraph(blocks: [start, outer, inner, show, end], connections: [
            link(start, outer), link(outer, inner, .loopBody), link(outer, end, .loopExit),
            link(inner, show, .loopBody), link(show, inner, .loopReturn), link(inner, outer, .loopExit)
        ])
        var interpreter = try Interpreter(graph: graph)
        #expect(try interpreter.run() == ["11", "12", "13", "21", "22", "23"])
    }

    // MARK: Input and types

    @Test func readStoresInput() throws {
        var interpreter = try Interpreter(graph: readGraph(.integer), input: QueuedInputProvider(["42"]))
        #expect(try interpreter.run() == ["42"])
        #expect(interpreter.variables == ["x": .integer(42)])
    }

    @Test func readRejectsWrongInputThenAcceptsNextAnswer() throws {
        var interpreter = try Interpreter(graph: readGraph(.integer), input: QueuedInputProvider(["cat", "7"]))
        let error = #expect(throws: ExecutionError.self) { try interpreter.run() }
        #expect(error?.reason == .invalidInput("cat", expected: .integer))
        #expect(try interpreter.run() == ["7"])
    }

    @Test func readWithoutAnswerWaits() throws {
        var interpreter = try Interpreter(graph: readGraph(.string))
        let error = #expect(throws: ExecutionError.self) { try interpreter.run() }
        #expect(error?.reason == .inputNeeded(variable: "x"))
    }

    @Test func assignmentKeepsDeclaredType() throws {
        var graph = AlgorithmGraph.scoreExample
        let index = try #require(graph.blocks.firstIndex { $0.type == .assignment })
        graph.blocks[index].expression = "\"ten\""
        var interpreter = try Interpreter(graph: graph)
        let error = #expect(throws: ExecutionError.self) { try interpreter.run() }
        #expect(error?.reason == .wrongType(variable: "score", expected: .integer, actual: .string))
    }

    // MARK: Stepping

    @Test func stepReportsBlockVariablesAndNewOutput() throws {
        let graph = AlgorithmGraph.scoreExample
        var interpreter = try Interpreter(graph: graph)
        var results: [StepResult] = []
        while let result = try interpreter.step() { results.append(result) }

        let types = results.compactMap { graph.block(id: $0.blockID)?.type }
        #expect(types == [.start, .declare, .assignment, .ifBlock, .write, .end])
        #expect(results.map { $0.variables["score"] } == [
            nil, .integer(0), .integer(10), .integer(10), .integer(10), .integer(10)
        ])
        #expect(results.map(\.newOutput) == [[], [], [], [], ["You win!"], []])
        #expect(results.map(\.isFinished) == [false, false, false, false, false, true])
        #expect(try interpreter.step() == nil)
    }
}
