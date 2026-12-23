import AVFoundation
import SwiftUI
import UIKit

enum MusicTrack: String, CaseIterable, Sendable {
    case menu, basics, variables, decisions, loops, final

    init(world: World) {
        switch world {
        case .basics: self = .basics
        case .variables: self = .variables
        case .decisions: self = .decisions
        case .loops: self = .loops
        case .final: self = .final
        }
    }

    /// The track for the screen on top of the navigation path.
    init(path: [AppRoute]) {
        switch path.last {
        case .level(let level): self.init(world: level.world)
        case .intro(let world): self.init(world: world)
        case nil, .map, .ending: self = .menu
        }
    }

    var fileName: String { "music_\(rawValue)" }
}

enum MusicJingle: String, CaseIterable, Sendable {
    case win, retry

    var fileName: String { "music_\(rawValue)" }
}

/// Decodes the bundled music into buffers of exactly one loop.
struct MusicLibrary {
    private struct Entry: Decodable {
        let start: Int
        let frames: Int
    }

    let bundle: Bundle
    private let entries: [String: Entry]

    init(bundle: Bundle = .main) {
        self.bundle = bundle
        let data = bundle.url(forResource: "music_manifest", withExtension: "json").flatMap { try? Data(contentsOf: $0) }
        entries = data.flatMap { try? JSONDecoder().decode([String: Entry].self, from: $0) } ?? [:]
    }

    func frameCount(_ name: String) -> Int? { entries[name]?.frames }

    /// The encoder's padding and the extra context around a loop are cut off, so looping has no gap.
    func buffer(_ name: String) -> AVAudioPCMBuffer? {
        guard let entry = entries[name],
              let url = bundle.url(forResource: name, withExtension: "m4a"),
              let file = try? AVAudioFile(forReading: url),
              file.length >= AVAudioFramePosition(entry.start + entry.frames),
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(entry.frames))
        else { return nil }
        file.framePosition = AVAudioFramePosition(entry.start)
        do {
            try file.read(into: buffer, frameCount: AVAudioFrameCount(entry.frames))
        } catch {
            return nil
        }
        return buffer.frameLength == AVAudioFrameCount(entry.frames) ? buffer : nil
    }
}

/// The game's background music and jingles.
@MainActor
final class MusicPlayer {
    static let enabledKey = "musicEnabled"
    static let shared = MusicPlayer()

    private let defaults: UserDefaults
    private let library: MusicLibrary
    private let otherAudioIsPlaying: () -> Bool
    private let engine = AVAudioEngine()
    /// Two players, so that one track can fade out while the next fades in.
    private let loopNodes = [AVAudioPlayerNode(), AVAudioPlayerNode()]
    private let jingleNode = AVAudioPlayerNode()
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private var front = 0
    private var jingleNumber = 0
    private var fadeTask: Task<Void, Never>?
    private var isConnected = false
    private var isInBackground = false
    private var isInterrupted = false
    private var fades: [Float] = [0, 0]
    private var level: Float = 0

    /// The track the current screen asks for, whether or not it can be heard.
    private(set) var requestedTrack: MusicTrack?
    /// The track loaded on the players.
    private(set) var playingTrack: MusicTrack?
    private(set) var isDucked = false

    init(
        defaults: UserDefaults = .standard,
        bundle: Bundle = .main,
        otherAudioIsPlaying: @escaping () -> Bool = { AVAudioSession.sharedInstance().isOtherAudioPlaying }
    ) {
        self.defaults = defaults
        library = MusicLibrary(bundle: bundle)
        self.otherAudioIsPlaying = otherAudioIsPlaying
        observeSystem()
    }

    var isEnabled: Bool {
        get { defaults.object(forKey: Self.enabledKey) as? Bool ?? true }
        set {
            defaults.set(newValue, forKey: Self.enabledKey)
            refresh()
        }
    }

    /// What should be audible right now.
    var audibleTrack: MusicTrack? {
        isEnabled && !isInBackground && !isInterrupted && !otherAudioIsPlaying() ? requestedTrack : nil
    }

    /// Quiet in general, and much quieter while Bolt talks.
    var targetVolume: Float { isDucked ? 0.07 : 0.25 }

    func play(_ track: MusicTrack) {
        requestedTrack = track
        refresh()
    }

    func stop() {
        requestedTrack = nil
        refresh()
    }

    func duck(_ isSpeaking: Bool) {
        isDucked = isSpeaking
        startFading()
    }

    func play(_ jingle: MusicJingle) {
        guard isEnabled, !isInBackground, !isInterrupted, !otherAudioIsPlaying(),
              let buffer = buffer(jingle.fileName), startEngine(format: buffer.format) else { return }
        jingleNode.stop()
        jingleNode.volume = jingle == .win ? 0.4 : 0.25
        jingleNumber += 1
        let number = jingleNumber
        jingleNode.scheduleBuffer(buffer, completionCallbackType: .dataPlayedBack) { @Sendable [weak self] _ in
            Task { @MainActor in self?.jingleEnded(number) }
        }
        jingleNode.play()
    }

    /// A node stays "playing" after its sound ends, which would keep the engine running.
    private func jingleEnded(_ number: Int) {
        // Stopping an old jingle also reports it as ended.
        guard number == jingleNumber else { return }
        jingleNode.stop()
        startFading()
    }

    // MARK: Playback

    private func refresh() {
        let track = audibleTrack
        if track != playingTrack {
            playingTrack = nil
            front = 1 - front
            loopNodes[front].stop()
            fades[front] = 0
            if let track, start(track) { playingTrack = track }
        }
        startFading()
    }

    private func start(_ track: MusicTrack) -> Bool {
        guard let buffer = buffer(track.fileName), startEngine(format: buffer.format) else { return false }
        let node = loopNodes[front]
        node.volume = 0
        node.scheduleBuffer(buffer, at: nil, options: .loops)
        node.play()
        return true
    }

    private func buffer(_ name: String) -> AVAudioPCMBuffer? {
        if let cached = buffers[name] { return cached }
        let buffer = library.buffer(name)
        buffers[name] = buffer
        return buffer
    }

    private func startEngine(format: AVAudioFormat) -> Bool {
        if !isConnected {
            // Ambient music obeys the silent switch and mixes with other apps. A category
            // chosen elsewhere, for example for the robot's voice, is left alone.
            let session = AVAudioSession.sharedInstance()
            if session.category == .soloAmbient { try? session.setCategory(.ambient) }
            for node in loopNodes + [jingleNode] {
                engine.attach(node)
                engine.connect(node, to: engine.mainMixerNode, format: format)
            }
            isConnected = true
        }
        if !engine.isRunning { try? engine.start() }
        return engine.isRunning
    }

    /// Moves the volumes towards their targets in small steps, which cross-fades between tracks.
    private func startFading() {
        fadeTask?.cancel()
        fadeTask = Task { [weak self] in
            while !Task.isCancelled, self?.fadeStep() == false {
                try? await Task.sleep(for: .milliseconds(30))
            }
        }
    }

    /// Returns true once every volume has arrived.
    private func fadeStep() -> Bool {
        func approach(_ value: inout Float, _ target: Float, by step: Float) -> Bool {
            value += max(-step, min(step, target - value))
            return value == target
        }
        var done = approach(&level, targetVolume, by: 0.015)
        for (index, node) in loopNodes.enumerated() {
            let isFront = index == front && playingTrack != nil
            done = approach(&fades[index], isFront ? 1 : 0, by: 0.05) && done
            node.volume = level * fades[index]
            if !isFront, fades[index] == 0 { node.stop() }
        }
        if done, playingTrack == nil, !jingleNode.isPlaying { engine.pause() }
        return done
    }

    // MARK: Interruptions

    private func observeSystem() {
        observe(UIApplication.didEnterBackgroundNotification) { $0.isInBackground = true }
        observe(UIApplication.willEnterForegroundNotification) { $0.isInBackground = false }
        // Also the moment to notice that the user started or stopped their own music.
        observe(UIApplication.didBecomeActiveNotification) {
            $0.isInBackground = false
            $0.isInterrupted = false
        }
        observe(AVAudioSession.silenceSecondaryAudioHintNotification) { _ in }
        observe(.AVAudioEngineConfigurationChange) { $0.playingTrack = nil }
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
        ) { [weak self] notification in
            let raw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            let began = raw == AVAudioSession.InterruptionType.began.rawValue
            MainActor.assumeIsolated {
                self?.isInterrupted = began
                if began { self?.playingTrack = nil }
                self?.refresh()
            }
        }
    }

    /// Applies a change and then brings playback in line with it.
    private func observe(_ name: Notification.Name, change: @escaping @MainActor @Sendable (MusicPlayer) -> Void) {
        NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                change(self)
                self.refresh()
            }
        }
    }
}

/// The music on/off button.
struct MusicToggle: View {
    @AppStorage(MusicPlayer.enabledKey) private var isOn = true

    var body: some View {
        Button("Music", systemImage: isOn ? "speaker.wave.2.fill" : "speaker.slash.fill") {
            MusicPlayer.shared.isEnabled = !isOn
        }
        .labelStyle(.iconOnly)
        .buttonStyle(BarButtonStyle())
        .accessibilityValue(isOn ? "On" : "Off")
    }
}

extension View {
    /// Plays a jingle for the result of a run.
    func musicJingles(for phase: PlayModel.Phase) -> some View {
        onChange(of: phase) { _, phase in
            switch phase {
            case .won: MusicPlayer.shared.play(.win)
            case .failed: MusicPlayer.shared.play(.retry)
            case .editing, .running, .paused: break
            }
        }
    }
}
