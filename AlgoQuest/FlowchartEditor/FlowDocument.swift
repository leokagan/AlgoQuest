import Foundation

/// A block and the blocks nested inside it.
struct FlowNode: Codable, Hashable, Identifiable, Sendable {
    var block: FlowchartBlock
    /// The True branch of an If, or the body of a loop.
    var inner: [FlowNode] = []
    /// The False branch of an If.
    var otherwise: [FlowNode] = []

    var id: UUID { block.id }

    func contains(_ id: UUID) -> Bool {
        self.id == id || (inner + otherwise).contains { $0.contains(id) }
    }
}

/// A place on an arrow where a block can be added.
struct FlowSlot: Hashable, Sendable {
    enum Branch: Hashable, Sendable {
        case inner, otherwise
    }

    /// `nil` for the main line between Start and End.
    var parent: UUID?
    var branch: Branch = .inner
    var index: Int
}

/// What the player edits. Because blocks are nested, the arrows always connect correctly;
/// `graph` turns the document into the explicit connections the interpreter runs.
struct FlowDocument: Codable, Hashable, Sendable {
    var start = FlowchartBlock(type: .start)
    var end = FlowchartBlock(type: .end)
    var nodes: [FlowNode] = []

    var allBlocks: [FlowchartBlock] {
        func flatten(_ nodes: [FlowNode]) -> [FlowchartBlock] {
            nodes.flatMap { [$0.block] + flatten($0.inner) + flatten($0.otherwise) }
        }
        return flatten(nodes)
    }

    var variableNames: [String] {
        var names: [String] = []
        for block in allBlocks {
            let name = block.type == .declare ? block.variableName : block.forLoop?.counter
            if let name, !name.isEmpty, !names.contains(name) { names.append(name) }
        }
        return names
    }

    // MARK: Editing

    mutating func insert(_ node: FlowNode, at slot: FlowSlot) {
        guard let parent = slot.parent else {
            nodes.insert(node, at: min(slot.index, nodes.count))
            return
        }
        Self.change(&nodes, id: parent) { owner in
            switch slot.branch {
            case .inner: owner.inner.insert(node, at: min(slot.index, owner.inner.count))
            case .otherwise: owner.otherwise.insert(node, at: min(slot.index, owner.otherwise.count))
            }
        }
    }

    mutating func update(_ block: FlowchartBlock) {
        Self.change(&nodes, id: block.id) { $0.block = block }
    }

    @discardableResult
    mutating func remove(_ id: UUID) -> FlowNode? {
        Self.remove(&nodes, id: id)
    }

    /// Moves a block with everything inside it. A block cannot move into itself.
    mutating func move(_ id: UUID, to slot: FlowSlot) {
        guard let origin = location(of: id) else { return }
        if let parent = slot.parent, node(parent) == nil || node(id)?.contains(parent) == true { return }
        guard let node = remove(id) else { return }

        var target = slot
        if origin.parent == slot.parent, origin.branch == slot.branch, origin.index < slot.index {
            target.index -= 1
        }
        insert(node, at: target)
    }

    func node(_ id: UUID) -> FlowNode? {
        func find(_ nodes: [FlowNode]) -> FlowNode? {
            for node in nodes {
                if node.id == id { return node }
                if let match = find(node.inner) ?? find(node.otherwise) { return match }
            }
            return nil
        }
        return find(nodes)
    }

    private func location(of id: UUID) -> FlowSlot? {
        func find(_ nodes: [FlowNode], _ parent: UUID?, _ branch: FlowSlot.Branch) -> FlowSlot? {
            for (index, node) in nodes.enumerated() {
                if node.id == id { return FlowSlot(parent: parent, branch: branch, index: index) }
                if let match = find(node.inner, node.id, .inner) ?? find(node.otherwise, node.id, .otherwise) {
                    return match
                }
            }
            return nil
        }
        return find(nodes, nil, .inner)
    }

    @discardableResult
    private static func change(_ nodes: inout [FlowNode], id: UUID, _ body: (inout FlowNode) -> Void) -> Bool {
        for index in nodes.indices {
            if nodes[index].id == id {
                body(&nodes[index])
                return true
            }
            if change(&nodes[index].inner, id: id, body) || change(&nodes[index].otherwise, id: id, body) {
                return true
            }
        }
        return false
    }

    private static func remove(_ nodes: inout [FlowNode], id: UUID) -> FlowNode? {
        if let index = nodes.firstIndex(where: { $0.id == id }) { return nodes.remove(at: index) }
        for index in nodes.indices {
            if let found = remove(&nodes[index].inner, id: id) ?? remove(&nodes[index].otherwise, id: id) {
                return found
            }
        }
        return nil
    }

    // MARK: Graph

    var graph: AlgorithmGraph {
        typealias Exit = (from: UUID, kind: ConnectionKind)
        var graph = AlgorithmGraph(blocks: [start] + allBlocks + [end])

        /// Connects a line of blocks and returns the arrows still waiting for a target.
        func connect(_ nodes: [FlowNode], from exits: [Exit]) -> [Exit] {
            var open = exits
            for node in nodes {
                graph.connections += open.map { FlowchartConnection(from: $0.from, to: node.id, kind: $0.kind) }
                switch node.block.type {
                case .ifBlock:
                    open = connect(node.inner, from: [(node.id, .ifTrue)])
                        + connect(node.otherwise, from: [(node.id, .ifFalse)])
                case .forLoop, .whileLoop:
                    graph.connections += connect(node.inner, from: [(node.id, .loopBody)]).map {
                        FlowchartConnection(from: $0.from, to: node.id, kind: $0.kind == .normal ? .loopReturn : $0.kind)
                    }
                    open = [(node.id, .loopExit)]
                default:
                    open = [(node.id, .normal)]
                }
            }
            return open
        }

        graph.connections += connect(nodes, from: [(start.id, .normal)]).map {
            FlowchartConnection(from: $0.from, to: end.id, kind: $0.kind)
        }
        return graph
    }
}
