import Foundation

struct VariableStore: Sendable {
    private(set) var values: [String: Value] = [:]
    private var declaringBlocks: [String: UUID] = [:]

    /// Creates the variable with a default value. The same block may run again inside a loop.
    mutating func declare(_ name: String, as type: DataType, by blockID: UUID) throws(ExecutionError) {
        if let owner = declaringBlocks[name], owner != blockID {
            throw ExecutionError(blockID: blockID, reason: .alreadyDeclared(name))
        }
        declaringBlocks[name] = blockID
        values[name] = .defaultValue(for: type)
    }

    /// Stores a value, keeping the variable's declared type.
    mutating func assign(_ value: Value, to name: String, by blockID: UUID) throws(ExecutionError) {
        guard let type = values[name]?.type else {
            throw ExecutionError(blockID: blockID, reason: .expression(.undefinedVariable(name)))
        }
        guard let converted = value.converted(to: type) else {
            throw ExecutionError(
                blockID: blockID,
                reason: .wrongType(variable: name, expected: type, actual: value.type)
            )
        }
        values[name] = converted
    }
}
