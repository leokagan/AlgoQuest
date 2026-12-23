import Foundation

struct BlockPosition: Codable, Hashable, Sendable {
    var x: Double = 0
    var y: Double = 0
}

/// Expressions are stored as source text; `start`, `end` and `step` may be any expression.
struct ForLoopSettings: Codable, Hashable, Sendable {
    var counter: String
    var start: String
    var end: String
    var step: String = "1"
}

/// One flowchart shape. Properties a block type does not use stay `nil`.
/// Links to other blocks live in `FlowchartConnection`, never here.
struct FlowchartBlock: Codable, Hashable, Identifiable, Sendable {
    var id = UUID()
    var type: BlockType
    /// Used by declare, assignment and read.
    var variableName: String?
    /// Used by declare.
    var dataType: DataType?
    /// Used by assignment (the new value) and write (the output).
    var expression: String?
    /// Used by ifBlock and whileLoop.
    var condition: String?
    /// Used by forLoop.
    var forLoop: ForLoopSettings?
    var position = BlockPosition()
}
