import Foundation

/// The operators and rules follow Flowgorithm's documentation.
enum BinaryOperator: String, Sendable {
    case add = "+", subtract = "-", multiply = "*", divide = "/", remainder = "%", power = "^"
    case concatenate = "&"
    case equal = "==", notEqual = "!="
    case greater = ">", less = "<", greaterOrEqual = ">=", lessOrEqual = "<="
    case and = "AND", or = "OR"

    private static let maximumTextLength = 10_000

    /// Other spellings Flowgorithm accepts.
    private static let aliases: [String: BinaryOperator] = [
        "=": .equal, "<>": .notEqual, "≠": .notEqual, "≤": .lessOrEqual, "≥": .greaterOrEqual,
        "&&": .and, "||": .or, "×": .multiply, "÷": .divide
    ]

    init?(symbol: String) {
        guard let match = BinaryOperator(rawValue: symbol) ?? Self.aliases[symbol] else { return nil }
        self = match
    }

    func apply(_ left: Value, _ right: Value) throws -> Value {
        switch self {
        case .add, .subtract, .multiply, .divide, .remainder, .power:
            try arithmetic(left, right)
        case .concatenate:
            try join(left, right)
        case .equal, .notEqual, .greater, .less, .greaterOrEqual, .lessOrEqual:
            .boolean(try comparison(left, right))
        case .and, .or:
            try logic(left, right)
        }
    }

    private func arithmetic(_ left: Value, _ right: Value) throws -> Value {
        // "+" joins text, and lets text be joined with any other value: "Score: " + score
        if self == .add, left.type == .string || right.type == .string {
            return try join(left, right)
        }
        guard let a = left.doubleValue, let b = right.doubleValue else {
            throw mismatch(left, right)
        }
        if self == .divide || self == .remainder, b == 0 {
            throw ExpressionError.divisionByZero
        }
        // "/" always gives a decimal answer, so 7 / 2 is 3.5.
        if self != .divide, self != .power, case .integer(let x) = left, case .integer(let y) = right {
            return .integer(try integerArithmetic(x, y))
        }

        let result = switch self {
        case .add: a + b
        case .subtract: a - b
        case .multiply: a * b
        case .divide: a / b
        case .power: pow(a, b)
        default: a.truncatingRemainder(dividingBy: b)
        }
        guard result.isFinite else { throw ExpressionError.numberTooBig }
        if self == .power, left.type == .integer, right.type == .integer, let whole = Int(exactly: result) {
            return .integer(whole)
        }
        return .real(result)
    }

    private func join(_ left: Value, _ right: Value) throws -> Value {
        let text = left.displayText + right.displayText
        // Repeated doubling in a loop would otherwise exhaust memory.
        guard text.utf8.count <= Self.maximumTextLength else { throw ExpressionError.textTooLong }
        return .string(text)
    }

    private func integerArithmetic(_ x: Int, _ y: Int) throws -> Int {
        let (result, overflow) = switch self {
        case .add: x.addingReportingOverflow(y)
        case .subtract: x.subtractingReportingOverflow(y)
        case .multiply: x.multipliedReportingOverflow(by: y)
        default: x.remainderReportingOverflow(dividingBy: y)
        }
        guard !overflow else { throw ExpressionError.numberTooBig }
        return result
    }

    private func comparison(_ left: Value, _ right: Value) throws -> Bool {
        switch (left, right) {
        case (.integer(let a), .integer(let b)):
            return compare(a, b)
        case (.string(let a), .string(let b)):
            return compare(a, b)
        case (.boolean(let a), .boolean(let b)) where self == .equal || self == .notEqual:
            return (a == b) == (self == .equal)
        default:
            guard let a = left.doubleValue, let b = right.doubleValue else { throw mismatch(left, right) }
            return compare(a, b)
        }
    }

    private func compare<T: Comparable>(_ a: T, _ b: T) -> Bool {
        switch self {
        case .equal: a == b
        case .notEqual: a != b
        case .greater: a > b
        case .less: a < b
        case .greaterOrEqual: a >= b
        default: a <= b
        }
    }

    private func logic(_ left: Value, _ right: Value) throws -> Value {
        guard case .boolean(let a) = left, case .boolean(let b) = right else {
            throw mismatch(left, right)
        }
        return .boolean(self == .and ? a && b : a || b)
    }

    private func mismatch(_ left: Value, _ right: Value) -> ExpressionError {
        .typeMismatch(symbol: rawValue, left.type, right.type)
    }
}
