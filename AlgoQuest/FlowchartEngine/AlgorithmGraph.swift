import Foundation

struct AlgorithmGraph: Codable, Hashable, Sendable {
    var blocks: [FlowchartBlock] = []
    var connections: [FlowchartConnection] = []

    func block(id: UUID) -> FlowchartBlock? {
        blocks.first { $0.id == id }
    }

    /// The block reached from `blockID` by following its connection of the given kind.
    func nextBlock(after blockID: UUID, via kind: ConnectionKind = .normal) -> FlowchartBlock? {
        connections
            .first { $0.from == blockID && $0.kind == kind }
            .flatMap { block(id: $0.to) }
    }
}
