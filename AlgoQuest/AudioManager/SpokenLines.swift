import CryptoKit
import Foundation

/// Every line Bolt says that is known in advance. Each one gets a recorded clip:
/// see `tools/voice/generate.py`.
enum SpokenLines {
    /// Add new sources of fixed speech to this sum.
    static var all: [String] {
        var seen: Set<String> = []
        return (levelLines + gameLines + errorLines + introLines + conceptLines).filter { seen.insert($0).inserted }
    }

    private static var levelLines: [String] {
        LevelCatalog.levels.flatMap { level in
            [level.lesson, level.winLine] + level.hints
                + level.required.map(LevelChecker.requiredLine)
                + level.cases.filter { !$0.inputs.isEmpty }.map(LevelChecker.wrongCaseLine)
        }
    }

    private static var gameLines: [String] {
        let outputCounts = LevelCatalog.levels.map { $0.cases[0].outputs.count }
        return [PlayModel.startLine, PlayModel.emptyLine, PlayModel.pieceLine, PlayModel.restLine, LevelChecker.quotesLine]
            + PlayModel.openers
            + (1...max(1, outputCounts.max() ?? 1)).map(PlayModel.missingLine)
    }

    private static var introLines: [String] {
        World.allCases.flatMap { IntroScript.scenes(for: $0).map(\.text) }
    }

    private static var conceptLines: [String] {
        Concept.allCases.flatMap { ConceptClip.clip(for: $0).sentences.compactMap { $0 } }
    }

    /// Errors whose message has no changing values.
    private static var errorLines: [String] {
        let id = UUID()
        let reasons: [ExecutionError.Reason] = [
            .incompleteBlock, .conditionNotBoolean(.integer), .loopNeedsNumbers, .loopStepIsZero,
            .stepLimitReached(LevelChecker.stepLimit),
        ]
        let expressions: [ExpressionError] = [
            .empty, .tooLong, .unfinished, .missingClosingParenthesis, .missingClosingQuote,
            .divisionByZero, .numberTooBig, .textTooLong,
        ]
        let kinds: [ConnectionKind] = [.ifTrue, .ifFalse, .loopBody, .loopReturn, .normal]
        let errors: [any Error] = reasons.map { ExecutionError(blockID: id, reason: $0) }
            + expressions
            + kinds.map { GraphValidationError.missingConnection(blockID: id, kind: $0) }
        let inputCounts = Set(LevelCatalog.levels.flatMap { $0.cases.map(\.inputs.count) })
        let inputNeeded = ExecutionError(blockID: id, reason: .inputNeeded(variable: ""))
        return errors.map { LevelChecker.message(for: $0, inputCount: 0) }
            + inputCounts.sorted().map { LevelChecker.message(for: inputNeeded, inputCount: $0) }
    }

    /// The file name of a line's clip. `generate.py` computes the same value.
    static func clipName(for text: String) -> String {
        SHA256.hash(data: Data(text.utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    /// The contents of `tools/voice/lines.txt`: the line, a tab, and how to pronounce it.
    static var fileContents: String {
        all.map { "\($0)\t\(SpeechNormaliser.spoken($0))\n" }.joined()
    }
}
