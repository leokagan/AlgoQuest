import Testing
@testable import AlgoQuest

@MainActor
struct EngineDebugModelTests {
    private let model = EngineDebugModel()

    @Test(arguments: [
        (6, "You win!", EngineDebugModel.RobotMood.celebrating),
        (5, "Try again!", .confused)
    ])
    func robotFollowsInterpreterOutput(score: Int, output: String, mood: EngineDebugModel.RobotMood) {
        model.startingScore = score
        #expect(model.robotMood == .waiting)
        model.run()
        #expect(model.output == [output])
        #expect(model.variables == ["score": .integer(score)])
        #expect(model.robotMood == mood)
        #expect(model.isFinished)
    }

    @Test func stepHighlightsOneBlockAtATime() {
        var types: [BlockType?] = []
        while !model.isFinished && types.count < 10 {
            model.step()
            types.append(model.graph.blocks.first { $0.id == model.activeBlockID }?.type)
        }
        #expect(types == [.start, .declare, .assignment, .ifBlock, .write, .end])
    }

    @Test func runContinuesAfterStepAndRestartsWhenFinished() {
        model.step()
        model.step()
        model.run()
        #expect(model.output == ["You win!"])
        model.run()
        #expect(model.output == ["You win!"])
    }

    @Test func changingScoreResetsTheRun() {
        model.run()
        model.startingScore = 3
        #expect(model.output.isEmpty)
        #expect(model.activeBlockID == nil)
        #expect(!model.isFinished)
    }
}
