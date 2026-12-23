import Foundation
import Testing
@testable import AlgoQuest

/// Model answers prove that every level can be solved with its own toolbox.
enum Solutions {
    static func declare(_ name: String, _ type: DataType = .integer) -> FlowNode {
        FlowNode(block: FlowchartBlock(type: .declare, variableName: name, dataType: type))
    }
    static func set(_ name: String, _ value: String) -> FlowNode {
        FlowNode(block: FlowchartBlock(type: .assignment, variableName: name, expression: value))
    }
    static func input(_ name: String) -> FlowNode {
        FlowNode(block: FlowchartBlock(type: .read, variableName: name))
    }
    static func output(_ value: String) -> FlowNode {
        FlowNode(block: FlowchartBlock(type: .write, expression: value))
    }
    static func when(_ condition: String, _ yes: [FlowNode], _ no: [FlowNode]) -> FlowNode {
        FlowNode(block: FlowchartBlock(type: .ifBlock, condition: condition), inner: yes, otherwise: no)
    }
    static func count(_ name: String, to end: String, _ body: [FlowNode]) -> FlowNode {
        FlowNode(block: FlowchartBlock(type: .forLoop, forLoop: ForLoopSettings(counter: name, start: "1", end: end)), inner: body)
    }
    static func repeating(_ condition: String, _ body: [FlowNode]) -> FlowNode {
        FlowNode(block: FlowchartBlock(type: .whileLoop, condition: condition), inner: body)
    }

    static var all: [Int: [FlowNode]] {
        [
            1: [output("\"Hello\"")],
            2: [output("1"), output("2"), output("3")],
            3: [output("5 + 3"), output("6 * 4")],
            4: [declare("coins"), set("coins", "10"), output("coins")],
            5: [declare("n"), input("n"), output("n * 2")],
            6: [declare("width"), declare("height"), input("width"), input("height"), output("width * height")],
            7: [declare("coins"), input("coins"), when("coins >= 10", [output("\"Open\"")], [output("\"Closed\"")])],
            8: [declare("a"), declare("b"), input("a"), input("b"), when("a > b", [output("a")], [output("b")])],
            9: [declare("n"), input("n"), when("n % 2 == 0", [output("\"Even\"")], [output("\"Odd\"")])],
            10: [count("i", to: "5", [output("i")])],
            11: [declare("n"), set("n", "3"), repeating("n > 0", [output("n"), set("n", "n - 1")]), output("\"Go!\"")],
            12: [declare("n"), declare("total"), input("n"), set("total", "0"),
                 count("i", to: "n", [set("total", "total + i")]), output("total")],
            13: [declare("n"), input("n"),
                 count("i", to: "n", [when("i % 2 == 0", [output("\"Jump\"")], [output("\"Step\"")])])],
            14: [output("\"Wake up\""), output("\"Eat\""), output("\"Play\"")],
            15: [declare("name", .string), input("name"), output("\"Hi \" + name")],
            16: [declare("age"), input("age"), when("age < 6 OR age > 60", [output("\"Free\"")], [output("\"Pay\"")])],
            17: [declare("weather", .string), declare("hours"), input("weather"), input("hours"),
                 when("weather == \"sunny\" AND hours >= 2", [output("\"Picnic\"")], [output("\"Home\"")])],
            18: [declare("snack"), declare("total"), set("total", "0"),
                 count("i", to: "3", [input("snack"), set("total", "total + snack")]), output("total")],
            19: [declare("word", .string), input("word"),
                 repeating("word != \"open\"", [output("\"No\""), input("word")]), output("\"Welcome\"")],
            20: [declare("n"), declare("total"), input("n"), set("total", "0"),
                 count("i", to: "n", [when("i % 2 == 0", [set("total", "total + i")], [])]), output("total")]
        ]
    }
}

@MainActor
struct LevelTests {
    private func makeProgress() throws -> ProgressStore {
        ProgressStore(defaults: try #require(UserDefaults(suiteName: "test-\(UUID().uuidString)")))
    }

    @Test func runContinuesAfterSteppingThenRestartsAfterStop() throws {
        let model = PlayModel(level: try level(1), progress: try makeProgress())
        model.edit { $0.nodes = [Solutions.output("\"Hello\"")] }
        model.step()
        model.step()
        #expect(model.phase == .paused)
        model.runImmediately()
        #expect(model.output == ["Hello"])
        model.stop()
        model.runImmediately()
        #expect(model.output == ["Hello"])
    }

    @Test(arguments: LevelCatalog.levels)
    func everyLevelIsSolvable(level: Level) throws {
        let nodes = try #require(Solutions.all[level.id])
        let progress = try makeProgress()
        let model = PlayModel(level: level, progress: progress)
        var events: [WorldEvent] = []
        model.onWorldEvent = { events.append($0) }
        model.edit { $0.nodes = nodes }
        #expect(model.document.allBlocks.allSatisfy { level.tools.contains($0.type) })
        model.runImmediately()
        #expect(model.phase == .won(stars: 3), "\(model.speech)")
        #expect(events.last == .win)
        let coins = events.filter { if case .collectCoin = $0 { true } else { false } }
        #expect(coins.count == level.cases[0].outputs.count)
        #expect(progress.stars[level.id] == 3)
    }

    private func level(_ id: Int) throws -> Level {
        try #require(LevelCatalog.levels.first { $0.id == id })
    }

    @Test(arguments: LevelCatalog.levels.filter { !$0.starter.isEmpty })
    func starterFailsAsGivenAndSurvivesUndo(level: Level) throws {
        let model = PlayModel(level: level, progress: try makeProgress())
        #expect(model.document.nodes == level.starter)
        #expect(model.document.allBlocks.allSatisfy { level.tools.contains($0.type) })
        #expect(!model.canUndo)
        model.runImmediately()
        #expect(model.phase == .failed)
        model.edit { $0.nodes = [] }
        model.undo()
        model.undo()
        #expect(model.document.nodes == level.starter)
    }

    @Test func catalogIsInOrder() {
        #expect(LevelCatalog.levels.map(\.id).sorted() == Array(1...20))
        #expect(LevelCatalog.levels.map(\.number) == Array(1...20))
        #expect(LevelCatalog.levels.map(\.world.rawValue) == LevelCatalog.levels.map(\.world.rawValue).sorted())
        for (level, next) in zip(LevelCatalog.levels, LevelCatalog.levels.dropFirst()) {
            #expect(LevelCatalog.next(after: level) == next)
        }
        #expect(LevelCatalog.levels.last.flatMap(LevelCatalog.next) == nil)
        #expect(LevelCatalog.levels.allSatisfy { !$0.hints.isEmpty && !$0.cases.isEmpty })
    }

    @Test func fixedAnswerFailsHiddenCases() throws {
        let model = PlayModel(level: try level(5), progress: try makeProgress())
        model.edit { $0.nodes = [Solutions.declare("n"), Solutions.input("n"), Solutions.output("8")] }
        model.runImmediately()
        #expect(model.phase == .failed)
        #expect(model.speech.contains("15"))
    }

    @Test func requiredBlockCannotBeSkipped() throws {
        let model = PlayModel(level: try level(10), progress: try makeProgress())
        model.edit { $0.nodes = (1...5).map { Solutions.output(String($0)) } }
        model.runImmediately()
        #expect(model.phase == .failed)
        #expect(model.speech.contains("For"))
    }

    @Test func wrongOutputStopsTheRobot() throws {
        let model = PlayModel(level: try level(2), progress: try makeProgress())
        var events: [WorldEvent] = []
        model.edit { $0.nodes = [Solutions.output("1"), Solutions.output("5")] }
        model.onWorldEvent = { events.append($0) }
        model.runImmediately()
        #expect(model.phase == .failed)
        #expect(events == [.reset(coins: 3), .say("1"), .collectCoin(0), .fail])
    }

    @Test func endlessLoopEndsWithFeedback() throws {
        let model = PlayModel(level: try level(11), progress: try makeProgress())
        model.edit { $0.nodes = [Solutions.declare("n"), Solutions.repeating("n == 0", [Solutions.set("n", "0")])] }
        model.runImmediately()
        #expect(model.phase == .failed)
        #expect(model.speech.contains("forever"))
    }

    @Test func undoRedoAndHints() throws {
        let progress = try makeProgress()
        let model = PlayModel(level: try level(1), progress: progress)
        model.edit { $0.nodes = [Solutions.output("\"Hello\"")] }
        model.undo()
        #expect(model.document.nodes.isEmpty)
        model.redo()
        #expect(model.document.nodes.count == 1)
        model.showHint()
        model.runImmediately()
        #expect(model.phase == .won(stars: 2))
    }

    @Test func progressIsSavedAndUnlocksInOrder() throws {
        let name = "test-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let progress = ProgressStore(defaults: defaults)
        #expect(progress.isUnlocked(LevelCatalog.levels[0]))
        #expect(!progress.isUnlocked(LevelCatalog.levels[1]))
        progress.record(stars: 2, for: LevelCatalog.levels[0])
        progress.record(stars: 1, for: LevelCatalog.levels[0])
        let reloaded = ProgressStore(defaults: defaults)
        #expect(reloaded.stars == [1: 2])
        #expect(reloaded.isUnlocked(LevelCatalog.levels[1]))
    }

    @Test func savedProgressFromFirstVersionIsKept() throws {
        for solved in 1...13 {
            let name = "test-\(UUID().uuidString)"
            let defaults = try #require(UserDefaults(suiteName: name))
            defer { defaults.removePersistentDomain(forName: name) }
            defaults.set((1...solved).map { "\($0):2" }.joined(separator: ","), forKey: "levelStars")
            _ = ProgressStore(defaults: defaults)
            let progress = ProgressStore(defaults: defaults)
            #expect(progress.stars == Dictionary(uniqueKeysWithValues: (1...solved).map { ($0, 2) }))
            for id in 1...min(solved + 1, 13) {
                #expect(progress.isUnlocked(try level(id)), "level \(id) after \(solved)")
            }
            #expect(progress.isUnlocked(try #require(progress.currentLevel)))
            #expect(progress.hasFinishedGame == (solved == 13))
        }
    }

    @Test func newPlayerCannotSkipNewLevels() throws {
        let progress = try makeProgress()
        progress.record(stars: 3, for: try level(1))
        progress.record(stars: 3, for: try level(2))
        #expect(progress.isUnlocked(try level(14)))
        #expect(!progress.isUnlocked(try level(3)))
    }
}
