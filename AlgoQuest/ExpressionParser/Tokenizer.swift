enum Token: Equatable, Sendable {
    case literal(Value)
    case variable(String)
    case binary(BinaryOperator)
    case not
    case leftParenthesis, rightParenthesis

    var text: String {
        switch self {
        case .literal(let value): value.displayText
        case .variable(let name): name
        case .binary(let op): op.rawValue
        case .not: "NOT"
        case .leftParenthesis: "("
        case .rightParenthesis: ")"
        }
    }
}

enum Tokenizer {
    static let maximumTokenCount = 500

    /// Keywords are not case-sensitive; variable names are.
    private static let keywords: [String: Token] = [
        "AND": .binary(.and), "OR": .binary(.or), "NOT": .not, "MOD": .binary(.remainder),
        "TRUE": .literal(.boolean(true)), "FALSE": .literal(.boolean(false))
    ]

    static func isValidVariableName(_ name: String) -> Bool {
        guard let first = name.first, first.isLetter || first == "_" else { return false }
        return name.allSatisfy(isNameCharacter) && keywords[name.uppercased()] == nil
    }

    static func tokenize(_ source: String) throws -> [Token] {
        var tokens: [Token] = []
        // iOS keyboards like to type curly quotes.
        var rest = Substring(String(source.map { "“”„".contains($0) ? "\"" : $0 }))

        while let character = rest.first {
            if character.isWhitespace {
                rest.removeFirst()
                continue
            }
            if character == "\"" {
                tokens.append(.literal(.string(try readString(&rest))))
            } else if isDigit(character) {
                tokens.append(.literal(try readNumber(&rest)))
            } else if character.isLetter || character == "_" {
                let name = String(rest.prefix(while: isNameCharacter))
                rest.removeFirst(name.count)
                tokens.append(keywords[name.uppercased()] ?? .variable(name))
            } else {
                tokens.append(try readSymbol(&rest))
            }
            guard tokens.count <= maximumTokenCount else { throw ExpressionError.tooLong }
        }
        return tokens
    }

    private static func isDigit(_ character: Character) -> Bool {
        ("0"..."9").contains(character)
    }

    private static func isNameCharacter(_ character: Character) -> Bool {
        character.isLetter || isDigit(character) || character == "_"
    }

    private static func readString(_ rest: inout Substring) throws -> String {
        rest.removeFirst()
        var result = ""
        while let character = rest.popFirst() {
            switch character {
            case "\"":
                return result
            case "\\":
                guard let escaped = rest.popFirst() else { throw ExpressionError.missingClosingQuote }
                result.append(escaped == "n" ? "\n" : escaped)
            default:
                result.append(character)
            }
        }
        throw ExpressionError.missingClosingQuote
    }

    private static func readNumber(_ rest: inout Substring) throws -> Value {
        var text = String(rest.prefix(while: isDigit))
        rest.removeFirst(text.count)

        if rest.first == "." {
            let fraction = rest.dropFirst().prefix(while: isDigit)
            guard !fraction.isEmpty else { throw ExpressionError.unexpectedCharacter(".") }
            text += "." + fraction
            rest.removeFirst(fraction.count + 1)
            guard let value = Double(text), value.isFinite else { throw ExpressionError.numberTooBig }
            return .real(value)
        }
        guard let value = Int(text) else { throw ExpressionError.numberTooBig }
        return .integer(value)
    }

    private static func readSymbol(_ rest: inout Substring) throws -> Token {
        // Two-character symbols first, so ">=" is not read as ">".
        for length in [2, 1] {
            let symbol = String(rest.prefix(length))
            let token: Token? = switch symbol {
            case "(": .leftParenthesis
            case ")": .rightParenthesis
            case "!", "¬": .not
            default: BinaryOperator(symbol: symbol).map(Token.binary)
            }
            if let token {
                rest.removeFirst(symbol.count)
                return token
            }
        }
        throw ExpressionError.unexpectedCharacter(rest.removeFirst())
    }
}
