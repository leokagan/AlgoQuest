import Foundation

/// Turns code in a line into words. Only the sound changes, never the text on screen.
enum SpeechNormaliser {
    /// In order: symbols that are talked about, then symbols used in code.
    private static let replacements: [(String, String)] = [
        ("“)”", "closing parenthesis"),
        ("> and <", "greater than and less than"),
        ("Use == to", "Use double equals to"),
        ("* to multiply", "star to multiply"),
        ("/ to divide", "slash to divide"),
        (">=", " is greater than or equal to "),
        ("<=", " is less than or equal to "),
        ("!=", " is not equal to "),
        ("==", " equals "),
        (" = ", " equals "),
        (" > ", " is greater than "),
        (" < ", " is less than "),
        ("+", " plus "),
        (" - ", " minus "),
        ("*", " times "),
        (" / ", " divided by "),
        ("%", " mod "),
        ("\"", ""),
        ("“", ""),
        ("”", ""),
    ]

    static func spoken(_ text: String) -> String {
        var result = replacements.reduce(text) { $0.replacingOccurrences(of: $1.0, with: $1.1) }
        // Capitals would be spelled out letter by letter.
        for word in ["START", "END", "AND", "OR", "IF", "FOR"] {
            result = result.replacingOccurrences(of: "\\b\(word)\\b", with: word.lowercased(), options: .regularExpression)
        }
        return result
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }
}
