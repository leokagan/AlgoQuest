import Foundation

enum ExpressionError: Error, Equatable, Sendable {
    case empty
    case tooLong
    case unexpectedCharacter(Character)
    case unexpectedSymbol(String)
    case unfinished
    case missingClosingParenthesis
    case missingClosingQuote
    case undefinedVariable(String)
    case typeMismatch(symbol: String, DataType, DataType)
    case operandMismatch(symbol: String, DataType)
    case divisionByZero
    case numberTooBig
    case textTooLong
}

extension ExpressionError: LocalizedError {
    var errorDescription: String? {
        switch self {
        case .empty:
            String(localized: "This box is empty. Try writing something in it!")
        case .tooLong:
            String(localized: "This is very long. Try splitting it into smaller steps.")
        case .unexpectedCharacter(let character):
            String(localized: "I don't understand “\(String(character))” here.")
        case .unexpectedSymbol(let symbol):
            String(localized: "I didn't expect “\(symbol)” here. Is something missing before it?")
        case .unfinished:
            String(localized: "This isn't finished yet. What comes next?")
        case .missingClosingParenthesis:
            String(localized: "A parenthesis is open. Add a “)” to close it.")
        case .missingClosingQuote:
            String(localized: "Your text needs a closing quote mark.")
        case .undefinedVariable(let name):
            String(localized: "I don't know “\(name)” yet. Declare it first, or check the spelling.")
        case .typeMismatch(let symbol, let left, let right):
            String(localized: "“\(symbol)” can't be used with \(left.friendlyName) and \(right.friendlyName).")
        case .operandMismatch(let symbol, let type):
            String(localized: "“\(symbol)” can't be used with \(type.friendlyName).")
        case .divisionByZero:
            String(localized: "Oops! You can't divide by zero.")
        case .numberTooBig:
            String(localized: "Wow, that number is too big for me!")
        case .textTooLong:
            String(localized: "That text got too long for me!")
        }
    }
}
