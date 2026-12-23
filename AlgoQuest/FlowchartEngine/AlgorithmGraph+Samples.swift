extension AlgorithmGraph {
    /// Declares `score`, sets it to 10, then writes a message depending on `score > 5`.
    static let scoreExample: AlgorithmGraph = {
        let start = FlowchartBlock(type: .start, position: BlockPosition(x: 0, y: 0))
        let declare = FlowchartBlock(
            type: .declare, variableName: "score", dataType: .integer,
            position: BlockPosition(x: 0, y: 120)
        )
        let assign = FlowchartBlock(
            type: .assignment, variableName: "score", expression: "10",
            position: BlockPosition(x: 0, y: 240)
        )
        let check = FlowchartBlock(
            type: .ifBlock, condition: "score > 5",
            position: BlockPosition(x: 0, y: 360)
        )
        let win = FlowchartBlock(
            type: .write, expression: "\"You win!\"",
            position: BlockPosition(x: 160, y: 480)
        )
        let retry = FlowchartBlock(
            type: .write, expression: "\"Try again!\"",
            position: BlockPosition(x: -160, y: 480)
        )
        let end = FlowchartBlock(type: .end, position: BlockPosition(x: 0, y: 600))

        return AlgorithmGraph(
            blocks: [start, declare, assign, check, win, retry, end],
            connections: [
                FlowchartConnection(from: start.id, to: declare.id),
                FlowchartConnection(from: declare.id, to: assign.id),
                FlowchartConnection(from: assign.id, to: check.id),
                FlowchartConnection(from: check.id, to: win.id, kind: .ifTrue),
                FlowchartConnection(from: check.id, to: retry.id, kind: .ifFalse),
                FlowchartConnection(from: win.id, to: end.id),
                FlowchartConnection(from: retry.id, to: end.id)
            ]
        )
    }()
}
