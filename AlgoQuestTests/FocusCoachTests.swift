import Foundation
import Testing
@testable import AlgoQuest

@MainActor
struct FocusCoachTests {
    private func makeModel(_ id: Int) throws -> (PlayModel, ProgressStore) {
        let level = try #require(LevelCatalog.levels.first { $0.id == id })
        let progress = ProgressStore(defaults: try #require(UserDefaults(suiteName: "test-\(UUID().uuidString)")))
        return (PlayModel(level: level, progress: progress), progress)
    }

    private func events(_ id: Int, _ nodes: [FlowNode]) throws -> [WorldEvent] {
        let (model, _) = try makeModel(id)
        model.edit { $0.nodes = nodes }
        var events: [WorldEvent] = []
        model.onWorldEvent = { events.append($0) }
        model.runImmediately()
        return events
    }

    @Test func everyLevelHasItsStory() {
        #expect(LevelCatalog.levels.allSatisfy { !$0.winLine.isEmpty })
        #expect(LevelCatalog.winLines.count == LevelCatalog.levels.count)
    }

    @Test func starPieceLinesSitOnTheLastLevelOfEachWorld() {
        let pieces = ["first star piece", "star piece two", "star piece three", "star piece four"]
        let levels = LevelCatalog.starPieceLevels
        #expect(levels.map(\.id) == [3, 6, 17, 19])
        for (level, words) in zip(levels, pieces) { #expect(level.winLine.contains(words)) }
        #expect(LevelCatalog.levels.filter { $0.winLine.contains("star piece") } == levels)
    }

    @Test func winningTheLastLevelOfAWorldGivesAPiece() throws {
        let (model, progress) = try makeModel(3)
        #expect(progress.starPieces == 0)
        model.edit { $0.nodes = Solutions.all[3] ?? [] }
        model.runImmediately()
        #expect(model.foundPieces == 1)
        #expect(model.spokenLines == [model.level.winLine, PlayModel.pieceLine, PlayModel.restLine])
        let (other, _) = try makeModel(1)
        other.edit { $0.nodes = Solutions.all[1] ?? [] }
        other.runImmediately()
        #expect(other.foundPieces == nil)
        #expect(other.spokenLines == [other.level.winLine])
    }

    @Test func mistakesStartWithRotatingOpeners() throws {
        let (model, _) = try makeModel(1)
        model.runImmediately()
        #expect(model.opener == "Ooh, a clue!")
        model.edit { $0.nodes = [Solutions.output("1")] }
        for opener in PlayModel.openers {
            model.runImmediately()
            #expect(model.opener == opener)
            #expect(model.spokenLines == [opener, model.speech])
        }
        model.stop()
        #expect(model.opener == nil)
    }

    @Test func theWorldHearsDecisionsLoopsAndInputs() throws {
        let choice = try events(7, Solutions.all[7] ?? [])
        #expect(choice.contains(.receive("12")))
        #expect(choice.contains(.decide(true)))
        #expect(!choice.contains(.say("coins = 12")))
        let loop = try events(10, Solutions.all[10] ?? [])
        #expect(loop.filter { if case .lap = $0 { true } else { false } } == (1...5).map(WorldEvent.lap))
        #expect(loop.filter { $0 == .loopDone }.count == 1)
    }
}
