import Foundation

enum GraphValidationError: Error, Equatable, Sendable {
    case noStart
    case multipleStarts
    case noEnd
    case endNotReachable
    /// A connection points to a block that does not exist.
    case danglingConnection(UUID)
    case missingConnection(blockID: UUID, kind: ConnectionKind)
    case extraConnection(blockID: UUID, kind: ConnectionKind)
}

extension GraphValidationError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .noStart: String(localized: "Your flowchart needs a START block.")
        case .multipleStarts: String(localized: "There can be only one START block.")
        case .noEnd: String(localized: "Your flowchart needs an END block.")
        case .endNotReachable: String(localized: "No path leads to END. Check your arrows!")
        case .danglingConnection: String(localized: "An arrow points to nothing.")
        case .missingConnection(_, .ifTrue): String(localized: "This IF needs a path for “true”.")
        case .missingConnection(_, .ifFalse): String(localized: "This IF needs a path for “false”.")
        case .missingConnection(_, .loopBody): String(localized: "This loop needs something to repeat.")
        case .missingConnection(_, .loopReturn): String(localized: "The steps in this loop need an arrow back to it.")
        case .missingConnection: String(localized: "This block needs an arrow to the next block.")
        case .extraConnection: String(localized: "This block has an arrow it doesn't need.")
        }
    }
}

extension BlockType {
    /// The connections a block must have: one from each group.
    /// The last block of a loop body uses `loopReturn` instead of `normal`.
    fileprivate var requiredConnections: [[ConnectionKind]] {
        switch self {
        case .end: []
        case .ifBlock: [[.ifTrue], [.ifFalse]]
        case .forLoop, .whileLoop: [[.loopBody], [.loopExit]]
        case .start, .declare, .assignment, .read, .write: [[.normal, .loopReturn]]
        }
    }
}

extension AlgorithmGraph {
    func validate() throws(GraphValidationError) {
        let starts = blocks.filter { $0.type == .start }
        guard let start = starts.first else { throw .noStart }
        guard starts.count == 1 else { throw .multipleStarts }
        guard blocks.contains(where: { $0.type == .end }) else { throw .noEnd }

        for connection in connections
        where block(id: connection.from) == nil || block(id: connection.to) == nil {
            throw .danglingConnection(connection.id)
        }

        for block in blocks {
            var unused = connections.filter { $0.from == block.id }
            for group in block.type.requiredConnections {
                guard let match = unused.firstIndex(where: { group.contains($0.kind) }) else {
                    throw .missingConnection(blockID: block.id, kind: group[0])
                }
                unused.remove(at: match)
            }
            if let extra = unused.first {
                throw .extraConnection(blockID: block.id, kind: extra.kind)
            }
        }

        let reachable = reachableBlockIDs(from: start.id)
        guard blocks.contains(where: { $0.type == .end && reachable.contains($0.id) }) else {
            throw .endNotReachable
        }

        for loop in blocks where loop.type == .forLoop || loop.type == .whileLoop {
            guard nextBlock(after: loop.id, via: .loopBody)?.id != loop.id else {
                throw .missingConnection(blockID: loop.id, kind: .loopBody)
            }
            let body = loopBodyIDs(of: loop.id)
            guard connections.contains(where: { $0.to == loop.id && body.contains($0.from) }) else {
                throw .missingConnection(blockID: loop.id, kind: .loopReturn)
            }
        }
    }

    /// Every block inside a loop, including nested loops, but not the loop block itself.
    func loopBodyIDs(of loopID: UUID) -> Set<UUID> {
        guard let first = nextBlock(after: loopID, via: .loopBody), first.id != loopID else { return [] }
        return reachableBlockIDs(from: first.id, stoppingAt: loopID)
    }

    private func reachableBlockIDs(from first: UUID, stoppingAt stop: UUID? = nil) -> Set<UUID> {
        var visited: Set<UUID> = [first]
        var pending = [first]
        while let id = pending.popLast() {
            for connection in connections where connection.from == id && connection.to != stop {
                if visited.insert(connection.to).inserted { pending.append(connection.to) }
            }
        }
        return visited
    }
}
