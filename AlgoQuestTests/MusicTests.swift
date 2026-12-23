import AVFoundation
import Foundation
import Testing
@testable import AlgoQuest

@MainActor
struct MusicTests {
    nonisolated private static let fileNames = MusicTrack.allCases.map(\.fileName)
        + MusicJingle.allCases.map(\.fileName)

    private func makeDefaults() -> UserDefaults {
        let name = "MusicTests-\(UUID().uuidString)"
        return UserDefaults(suiteName: name)!
    }

    @Test(arguments: fileNames)
    func everySoundIsBundledAndDecodesToItsExactLength(_ name: String) throws {
        let library = MusicLibrary()
        let buffer = try #require(library.buffer(name))
        #expect(Int(buffer.frameLength) == library.frameCount(name))
        #expect(buffer.format.channelCount == 1)
        let samples = UnsafeBufferPointer(start: try #require(buffer.floatChannelData)[0], count: Int(buffer.frameLength))
        let peak = samples.reduce(0) { max($0, abs($1)) }
        #expect(peak > 0.05)
        #expect(peak < 0.99)
    }

    @Test func eachRouteHasTheRightTrack() throws {
        #expect(MusicTrack(path: []) == .menu)
        #expect(MusicTrack(path: [.map]) == .menu)
        #expect(MusicTrack(path: [.map, .ending]) == .menu)
        for world in World.allCases {
            let level = try #require(LevelCatalog.levels.first { $0.world == world })
            #expect(MusicTrack(path: [.map, .level(level)]) == MusicTrack(world: world))
            #expect(MusicTrack(path: [.map, .intro(world)]) == MusicTrack(world: world))
        }
        #expect(Set(World.allCases.map { MusicTrack(world: $0) }).count == World.allCases.count)
    }

    @Test func settingIsOnByDefaultAndSilencesTheMusic() {
        let defaults = makeDefaults()
        let player = MusicPlayer(defaults: defaults, otherAudioIsPlaying: { false })
        #expect(player.isEnabled)
        player.play(.loops)
        #expect(player.audibleTrack == .loops)
        player.isEnabled = false
        #expect(player.audibleTrack == nil)
        #expect(player.playingTrack == nil)
        #expect(!MusicPlayer(defaults: defaults).isEnabled)
        player.isEnabled = true
        #expect(player.audibleTrack == .loops)
        player.stop()
        #expect(player.audibleTrack == nil)
    }

    @Test func staysQuietWhileOtherAudioPlays() {
        let player = MusicPlayer(defaults: makeDefaults(), otherAudioIsPlaying: { true })
        player.play(.menu)
        #expect(player.audibleTrack == nil)
        #expect(player.playingTrack == nil)
    }

    @Test func musicIsQuieterWhileBoltTalks() {
        let player = MusicPlayer(defaults: makeDefaults(), otherAudioIsPlaying: { false })
        player.play(.basics)
        let usual = player.targetVolume
        player.duck(true)
        #expect(player.targetVolume < usual / 2)
        player.duck(false)
        #expect(player.targetVolume == usual)
        player.stop()
    }
}
