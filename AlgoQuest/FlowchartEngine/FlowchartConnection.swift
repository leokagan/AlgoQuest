import Foundation

enum ConnectionKind: String, Codable, CaseIterable, Sendable {
    case normal
    case ifTrue, ifFalse
    /// Loop block to the first block of its body.
    case loopBody
    /// Loop block to the block that follows the loop.
    case loopExit
    /// Last block of the body back to the loop block.
    case loopReturn
}

struct FlowchartConnection: Codable, Hashable, Identifiable, Sendable {
    var id = UUID()
    var from: UUID
    var to: UUID
    var kind: ConnectionKind = .normal
}
