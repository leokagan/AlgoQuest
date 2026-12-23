import AVFoundation

/// Reads the robot's lines aloud in English: a recorded clip when there is one,
/// otherwise the best voice installed on the device.
@MainActor
final class RobotVoice {
    static let enabledKey = "robotVoiceEnabled"
    private let synthesizer = AVSpeechSynthesizer()
    private var player: AVAudioPlayer?

    func speak(_ text: String) {
        stop()
        // Ambient respects the silent switch and lets the user's music play on.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        if let url = Self.clipURL(for: text), let clip = try? AVAudioPlayer(contentsOf: url) {
            player = clip
            clip.play()
            return
        }
        let utterance = AVSpeechUtterance(string: SpeechNormaliser.spoken(text))
        utterance.voice = Self.fallbackVoice
        utterance.pitchMultiplier = 1
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        synthesizer.speak(utterance)
    }

    func stop() {
        player?.stop()
        player = nil
        synthesizer.stopSpeaking(at: .immediate)
    }

    static func clipURL(for text: String) -> URL? {
        Bundle.main.url(forResource: SpokenLines.clipName(for: text), withExtension: "m4a")
    }

    // MARK: Fallback voice

    struct Candidate {
        let identifier: String
        let language: String
        let quality: AVSpeechSynthesisVoiceQuality
        var isNovelty = false
    }

    /// Premium, then enhanced, then default US English. Never a novelty or old robotic voice.
    static func bestVoiceIdentifier(in candidates: [Candidate]) -> String? {
        candidates
            .filter {
                $0.language == "en-US" && !$0.isNovelty
                    && !$0.identifier.contains(".eloquence.")
                    && !$0.identifier.contains(".speech.synthesis.")
            }
            .max { rank($0) < rank($1) }?
            .identifier
    }

    private static func rank(_ voice: Candidate) -> (Int, Int, String) {
        // Among equals, Samantha is the friendliest of the built-in voices.
        (voice.quality.rawValue, voice.identifier.hasSuffix("Samantha") ? 1 : 0, voice.identifier)
    }

    private static var fallbackVoice: AVSpeechSynthesisVoice? {
        let candidates = AVSpeechSynthesisVoice.speechVoices().map {
            Candidate(
                identifier: $0.identifier, language: $0.language, quality: $0.quality,
                isNovelty: $0.voiceTraits.contains(.isNoveltyVoice)
            )
        }
        return bestVoiceIdentifier(in: candidates).flatMap(AVSpeechSynthesisVoice.init(identifier:))
            ?? AVSpeechSynthesisVoice(language: "en-US")
    }
}
