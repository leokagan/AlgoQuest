import Foundation

/// Decides whether an algorithm really solves a level.
enum LevelChecker {
    static let stepLimit = 500

    static func matches(_ actual: String, _ expected: String) -> Bool {
        actual.trimmingCharacters(in: .whitespacesAndNewlines)
            .compare(expected, options: .caseInsensitive) == .orderedSame
    }

    /// Runs every case. Returns `nil` if the level is solved, or the robot's feedback if not.
    static func problem(in graph: AlgorithmGraph, for level: Level) -> String? {
        for type in level.required where !graph.blocks.contains(where: { $0.type == type }) {
            return requiredLine(type)
        }
        for test in level.cases {
            do {
                var interpreter = try Interpreter(
                    graph: graph, input: QueuedInputProvider(test.inputs), stepLimit: stepLimit
                )
                let output = try interpreter.run()
                guard output.count == test.outputs.count, zip(output, test.outputs).allSatisfy(matches) else {
                    return wrongCaseLine(test)
                }
            } catch {
                return message(for: error, inputCount: test.inputs.count)
            }
        }
        return nil
    }

    static func requiredLine(_ type: BlockType) -> String {
        "Good result! Now try to solve it with \(type == .assignment ? "an" : "a") \(type.title) block."
    }

    static func wrongCaseLine(_ test: TestCase) -> String {
        let inputs = test.inputs.joined(separator: ", ")
        let expected = test.outputs.joined(separator: ", ")
        return "It works once, but not for the input \(inputs). I expected \(expected)."
    }

    static func message(for error: Error, inputCount count: Int) -> String {
        if let error = error as? ExecutionError, case .inputNeeded = error.reason {
            return count == 0
                ? "This level has no inputs. Try it without an Input block."
                : "This level gives only \(count) input\(count == 1 ? "" : "s"). You have too many Input blocks."
        }
        return error.localizedDescription
    }
}
