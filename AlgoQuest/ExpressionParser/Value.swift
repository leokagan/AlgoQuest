import Foundation

enum Value: Codable, Hashable, Sendable {
    case integer(Int)
    case real(Double)
    case string(String)
    case boolean(Bool)

    var type: DataType {
        switch self {
        case .integer: .integer
        case .real: .real
        case .string: .string
        case .boolean: .boolean
        }
    }

    /// Text shown to the player. Whole reals drop the decimals, so `10 / 2` reads "5".
    var displayText: String {
        switch self {
        case .integer(let value): String(value)
        case .real(let value): Int(exactly: value).map(String.init) ?? String(value)
        case .string(let value): value
        case .boolean(let value): value ? "true" : "false"
        }
    }

    var doubleValue: Double? {
        switch self {
        case .integer(let value): Double(value)
        case .real(let value): value
        case .string, .boolean: nil
        }
    }

    static func defaultValue(for type: DataType) -> Value {
        switch type {
        case .integer: .integer(0)
        case .real: .real(0)
        case .string: .string("")
        case .boolean: .boolean(false)
        }
    }

    /// The value converted for storage in a variable of `type`, or `nil` if it does not fit.
    /// As in Flowgorithm, storing a real in an integer drops the fraction.
    func converted(to type: DataType) -> Value? {
        switch (self, type) {
        case (.integer(let value), .real): .real(Double(value))
        case (.real(let value), .integer): Int(exactly: value.rounded(.towardZero)).map(Value.integer)
        default: self.type == type ? self : nil
        }
    }
}

extension DataType {
    var friendlyName: String {
        switch self {
        case .integer: String(localized: "a whole number")
        case .real: String(localized: "a decimal number")
        case .string: String(localized: "text")
        case .boolean: String(localized: "true or false")
        }
    }
}
