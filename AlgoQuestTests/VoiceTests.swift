import Foundation
import Testing
@testable import AlgoQuest

@MainActor
struct VoiceTests {
    @Test func clipNameMatchesPython() {
        // hashlib.sha256(text.encode()).hexdigest()[:16]
        #expect(SpokenLines.clipName(for: "Yes! Your algorithm works! “é”") == "9ba2f25667521c09")
    }

    /// Rewrites lines.txt when the game's text has changed.
    @Test func linesFileIsUpToDate() throws {
        let file = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "tools/voice/lines.txt")
        let expected = SpokenLines.fileContents
        guard (try? String(contentsOf: file, encoding: .utf8)) != expected else { return }
        try expected.write(to: file, atomically: true, encoding: .utf8)
        Issue.record("lines.txt was out of date and has been rewritten. Now run tools/voice/generate.py.")
    }

    @Test func everyFixedLineHasAClip() {
        let missing = SpokenLines.all.filter { RobotVoice.clipURL(for: $0) == nil }
        #expect(missing.isEmpty)
    }

    @Test(arguments: [
        ("Ask the question n % 2 == 0.", "Ask the question n mod 2 equals 0."),
        ("\"10 or more\" is written coins >= 10.", "10 or more is written coins is greater than or equal to 10."),
        ("Output n * 2.", "Output n times 2."),
        ("Output \"Hi \" + name.", "Output Hi plus name."),
        ("Assign n = n - 1.", "Assign n equals n minus 1."),
        ("Compare with > and <.", "Compare with greater than and less than."),
        ("This IF needs a path for “true”.", "This if needs a path for true."),
        ("Mixed-Up Morning", "Mixed-Up Morning"),
    ])
    func normaliser(text: String, spoken: String) {
        #expect(SpeechNormaliser.spoken(text) == spoken)
    }

    @Test func picksTheBestUSVoiceAndSkipsNovelties() {
        typealias Voice = RobotVoice.Candidate
        let plain = Voice(identifier: "a.compact.en-US.Samantha", language: "en-US", quality: .default)
        let other = Voice(identifier: "z.compact.en-US.Zed", language: "en-US", quality: .default)
        let enhanced = Voice(identifier: "a.enhanced.en-US.Ava", language: "en-US", quality: .enhanced)
        let premium = Voice(identifier: "a.premium.en-US.Zoe", language: "en-US", quality: .premium)
        let novelty = Voice(identifier: "a.Bells", language: "en-US", quality: .premium, isNovelty: true)
        let british = Voice(identifier: "a.premium.en-GB.Kate", language: "en-GB", quality: .premium)
        let fred = Voice(identifier: "com.apple.speech.synthesis.voice.Fred", language: "en-US", quality: .premium)

        #expect(RobotVoice.bestVoiceIdentifier(in: [plain, enhanced, premium, novelty]) == premium.identifier)
        #expect(RobotVoice.bestVoiceIdentifier(in: [plain, enhanced, british, fred]) == enhanced.identifier)
        #expect(RobotVoice.bestVoiceIdentifier(in: [other, plain, novelty]) == plain.identifier)
        #expect(RobotVoice.bestVoiceIdentifier(in: [novelty, british]) == nil)
    }
}
