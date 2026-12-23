enum BlockType: String, Codable, CaseIterable, Sendable {
    case start, end
    case declare, assignment
    case ifBlock, forLoop, whileLoop
    case read, write
}
