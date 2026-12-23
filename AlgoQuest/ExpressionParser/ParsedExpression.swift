/// An expression that was checked once and can be evaluated many times.
struct ParsedExpression: Sendable {
    fileprivate indirect enum Node: Sendable {
        case literal(Value)
        case variable(String)
        case negate(Node)
        case not(Node)
        case binary(BinaryOperator, Node, Node)
    }

    private let root: Node

    init(_ source: String) throws {
        var parser = Parser(tokens: try Tokenizer.tokenize(source))
        root = try parser.parse()
    }

    func evaluate(with variables: [String: Value] = [:]) throws -> Value {
        try Self.evaluate(root, variables)
    }

    private static func evaluate(_ node: Node, _ variables: [String: Value]) throws -> Value {
        switch node {
        case .literal(let value):
            return value
        case .variable(let name):
            guard let value = variables[name] else { throw ExpressionError.undefinedVariable(name) }
            return value
        case .negate(let operand):
            let value = try evaluate(operand, variables)
            guard value.doubleValue != nil else {
                throw ExpressionError.operandMismatch(symbol: "-", value.type)
            }
            if case .real(let number) = value { return .real(-number) }
            return try BinaryOperator.subtract.apply(.integer(0), value)
        case .not(let operand):
            let value = try evaluate(operand, variables)
            guard case .boolean(let flag) = value else {
                throw ExpressionError.operandMismatch(symbol: "NOT", value.type)
            }
            return .boolean(!flag)
        case .binary(let op, let left, let right):
            // Both sides are always evaluated, so mistakes never hide behind AND / OR.
            return try op.apply(evaluate(left, variables), evaluate(right, variables))
        }
    }
}

/// Recursive descent. From loosest to tightest:
/// OR, AND, comparison, &, + -, * / %, ^, unary - and NOT, parentheses.
private struct Parser {
    typealias Node = ParsedExpression.Node

    private static let maximumDepth = 50
    private static let binaryLevels: [Set<BinaryOperator>] = [
        [.equal, .notEqual, .greater, .less, .greaterOrEqual, .lessOrEqual],
        [.concatenate],
        [.add, .subtract],
        [.multiply, .divide, .remainder],
        [.power]
    ]

    private let tokens: [Token]
    private var index = 0
    private var depth = 0

    init(tokens: [Token]) {
        self.tokens = tokens
    }

    private var current: Token? {
        index < tokens.count ? tokens[index] : nil
    }

    mutating func parse() throws -> Node {
        guard !tokens.isEmpty else { throw ExpressionError.empty }
        let node = try parseOr()
        if let extra = current { throw ExpressionError.unexpectedSymbol(extra.text) }
        return node
    }

    private mutating func parseOr() throws -> Node {
        var left = try parseAnd()
        while take(oneOf: [.or]) != nil { left = .binary(.or, left, try parseAnd()) }
        return left
    }

    private mutating func parseAnd() throws -> Node {
        var left = try parseBinary(level: 0)
        while take(oneOf: [.and]) != nil { left = .binary(.and, left, try parseBinary(level: 0)) }
        return left
    }

    private mutating func parseBinary(level: Int) throws -> Node {
        guard level < Self.binaryLevels.count else { return try parseUnary() }
        var left = try parseBinary(level: level + 1)
        while let op = take(oneOf: Self.binaryLevels[level]) {
            left = .binary(op, left, try parseBinary(level: level + 1))
        }
        return left
    }

    private mutating func parseUnary() throws -> Node {
        if current == .not {
            index += 1
            return .not(try nested { try $0.parseUnary() })
        }
        guard take(oneOf: [.subtract]) != nil else { return try parsePrimary() }
        return .negate(try nested { try $0.parseUnary() })
    }

    private mutating func parsePrimary() throws -> Node {
        guard let token = current else { throw ExpressionError.unfinished }
        index += 1
        switch token {
        case .literal(let value):
            return .literal(value)
        case .variable(let name):
            return .variable(name)
        case .leftParenthesis:
            let node = try nested { try $0.parseOr() }
            guard let closing = current else { throw ExpressionError.missingClosingParenthesis }
            guard closing == .rightParenthesis else { throw ExpressionError.unexpectedSymbol(closing.text) }
            index += 1
            return node
        case .binary, .not, .rightParenthesis:
            throw ExpressionError.unexpectedSymbol(token.text)
        }
    }

    private mutating func take(oneOf operators: Set<BinaryOperator>) -> BinaryOperator? {
        guard case .binary(let op) = current, operators.contains(op) else { return nil }
        index += 1
        return op
    }

    /// Limits nesting so that very deep input cannot overflow the stack.
    private mutating func nested(_ body: (inout Parser) throws -> Node) throws -> Node {
        guard depth < Self.maximumDepth else { throw ExpressionError.tooLong }
        depth += 1
        defer { depth -= 1 }
        return try body(&self)
    }
}
