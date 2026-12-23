import Testing
@testable import AlgoQuest

struct ExpressionParserTests {
    private func evaluate(_ source: String, _ variables: [String: Value] = [:]) throws -> Value {
        try ParsedExpression(source).evaluate(with: variables)
    }

    @Test(arguments: [
        ("2 + 3 * 4", Value.integer(14)),
        ("(2 + 3) * 4", .integer(20)),
        ("2 * (3 + (4 - 1))", .integer(12)),
        ("10 - 3 - 2", .integer(5)),
        ("-2 * 3", .integer(-6)),
        ("2 - -3", .integer(5)),
        ("7 % 4 + 1", .integer(4)),
        ("7 / 2", .real(3.5)),
        ("1.5 + 1", .real(2.5)),
        ("1 + 3 ^ 2", .integer(10)), ("7 mod 4", .integer(3)), ("6 / 3 * 2", .real(4)),
        ("\"n: \" & 1 + 2", .string("n: 3")), ("“hi”", .string("hi")),
        ("2 + 3 > 4 AND 1 < 2", .boolean(true))
    ])
    func arithmeticAndPrecedence(source: String, expected: Value) throws {
        #expect(try evaluate(source) == expected)
    }

    @Test(arguments: [
        ("5 == 5", true), ("5 == 6", false),
        ("5 != 6", true), ("5 != 5", false),
        ("6 > 5", true), ("5 > 5", false),
        ("5 < 6", true), ("5 < 5", false),
        ("5 >= 5", true), ("4 >= 5", false),
        ("5 <= 5", true), ("6 <= 5", false),
        ("2 == 2.0", true), ("\"a\" == \"a\"", true), ("true != false", true)
    ])
    func comparisons(source: String, expected: Bool) throws {
        #expect(try evaluate(source) == .boolean(expected))
    }

    @Test(arguments: [
        ("true AND true", true), ("true AND false", false),
        ("false OR true", true), ("false OR false", false),
        ("NOT false", true), ("NOT true", false),
        ("true OR true AND false", true),
        ("(true OR true) AND false", false),
        ("NOT (1 > 2)", true),
        ("!false && true", true), ("1 = 2 || 2 <> 3", true),
        ("not true or true", true)
    ])
    func logic(source: String, expected: Bool) throws {
        #expect(try evaluate(source) == .boolean(expected))
    }

    @Test func stringConcatenation() throws {
        #expect(try evaluate("\"Hello, \" + name", ["name": .string("Ada")]) == .string("Hello, Ada"))
        #expect(try evaluate("\"Score: \" + score", ["score": .integer(10)]) == .string("Score: 10"))
    }

    @Test(arguments: [
        ("lives + 1", ExpressionError.undefinedVariable("lives")),
        ("\"cat\" - 1", .typeMismatch(symbol: "-", .string, .integer)),
        ("true + 1", .typeMismatch(symbol: "+", .boolean, .integer)),
        ("\"5\" == 5", .typeMismatch(symbol: "==", .string, .integer)),
        ("1 AND true", .typeMismatch(symbol: "AND", .integer, .boolean)),
        ("NOT 1", .operandMismatch(symbol: "NOT", .integer)),
        ("1 / 0", .divisionByZero),
        ("1 % 0", .divisionByZero),
        ("9223372036854775807 + 1", .numberTooBig),
        ("", .empty),
        ("2 +", .unfinished),
        ("(2 + 3", .missingClosingParenthesis),
        ("2 3", .unexpectedSymbol("3")),
        ("\"hi", .missingClosingQuote),
        ("2 $ 3", .unexpectedCharacter("$"))
    ])
    func errors(source: String, expected: ExpressionError) {
        #expect(throws: expected) { try evaluate(source) }
    }

    @Test func veryDeepNestingIsRejected() {
        let source = String(repeating: "(", count: 200) + "1" + String(repeating: ")", count: 200)
        #expect(throws: ExpressionError.tooLong) { try evaluate(source) }
    }

    @Test func errorsAreReadable() {
        #expect(ExpressionError.undefinedVariable("lives").localizedDescription.contains("lives"))
        #expect(ExpressionError.divisionByZero.localizedDescription == "Oops! You can't divide by zero.")
    }
}
