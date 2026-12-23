import AVFoundation

/// Reads the robot's lines aloud in English: a recorded clip when there is one,
/// otherwise the best voice installed on the device.
@MainActor
final class RobotVoice: NSObject {
    static let enabledKey = "robotVoiceEnabled"
    /// The one that is talking now. Only it may turn the music up again.
    private static weak var active: RobotVoice?
    private let synthesizer = AVSpeechSynthesizer()
    private var player: AVAudioPlayer?
    private var utterance: AVSpeechUtterance?
    private var waiting: [String] = []

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String) {
        speak([text])
    }

    /// Says the lines one after another.
    func speak(_ lines: [String]) {
        silence()
        // Ambient respects the silent switch and lets the user's music play on.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        waiting = lines
        Self.active = self
        MusicPlayer.shared.duck(true)
        sayNext()
    }

    func stop() {
        silence()
        guard Self.active === self else { return }
        Self.active = nil
        MusicPlayer.shared.duck(false)
    }

    private func silence() {
        waiting = []
        player?.stop()
        player = nil
        utterance = nil
        synthesizer.stopSpeaking(at: .immediate)
    }

    private func sayNext() {
        player = nil
        utterance = nil
        guard !waiting.isEmpty else { return stop() }
        let text = waiting.removeFirst()
        if let url = Self.clipURL(for: text), let clip = try? AVAudioPlayer(contentsOf: url) {
            clip.delegate = self
            player = clip
            if clip.play() { return }
            player = nil
        }
        let line = AVSpeechUtterance(string: SpeechNormaliser.spoken(text))
        line.voice = Self.fallbackVoice
        line.pitchMultiplier = 1
        line.rate = AVSpeechUtteranceDefaultSpeechRate
        utterance = line
        synthesizer.speak(line)
    }

    /// Ignores the end of a line that has already been replaced.
    private func finished(_ id: ObjectIdentifier) {
        let current = player.map(ObjectIdentifier.init) ?? utterance.map(ObjectIdentifier.init)
        if id == current { sayNext() }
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

extension RobotVoice: AVAudioPlayerDelegate, AVSpeechSynthesizerDelegate {
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let id = ObjectIdentifier(player)
        Task { @MainActor in self.finished(id) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in self.finished(id) }
    }
}
