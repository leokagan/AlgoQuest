import Foundation

/// A problem in one block, found while preparing or running the algorithm.
struct ExecutionError: Error, Equatable, Sendable {
    enum Reason: Equatable, Sendable {
        case incompleteBlock
        case invalidVariableName(String)
        case alreadyDeclared(String)
        case expression(ExpressionError)
        case wrongType(variable: String, expected: DataType, actual: DataType)
        case conditionNotBoolean(DataType)
        case loopNeedsNumbers
        case loopStepIsZero
        /// Not fatal: call `step()` again once the input provider has an answer.
        case inputNeeded(variable: String)
        case invalidInput(String, expected: DataType)
        case stepLimitReached(Int)
    }

    let blockID: UUID
    let reason: Reason
}

extension ExecutionError: LocalizedError {
    var errorDescription: String? {
        switch reason {
        case .incompleteBlock:
            String(localized: "This block isn't filled in yet.")
        case .invalidVariableName(let name):
            String(localized: "“\(name)” can't be a variable name. Start with a letter and don't use spaces.")
        case .alreadyDeclared(let name):
            String(localized: "“\(name)” is already declared. Pick another name.")
        case .expression(let error):
            error.errorDescription
        case .wrongType(let variable, let expected, let actual):
            String(localized: "“\(variable)” holds \(expected.friendlyName), but you gave it \(actual.friendlyName).")
        case .conditionNotBoolean:
            String(localized: "This question must have a true or false answer, like score > 5.")
        case .loopNeedsNumbers:
            String(localized: "A FOR loop can only count with numbers.")
        case .loopStepIsZero:
            String(localized: "A step of 0 never gets anywhere. Try 1!")
        case .inputNeeded(let variable):
            String(localized: "Waiting for a value for “\(variable)”.")
        case .invalidInput(let text, let expected):
            String(localized: "“\(text)” doesn't fit. I need \(expected.friendlyName).")
        case .stepLimitReached(let limit):
            String(localized: "I ran \(limit) steps and didn't finish. Is a loop running forever?")
        }
    }
}
