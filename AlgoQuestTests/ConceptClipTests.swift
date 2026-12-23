import Foundation
import Testing
@testable import AlgoQuest

struct ConceptClipTests {
    @Test(arguments: Concept.allCases)
    func exampleRunsRightAndIsExplained(_ concept: Concept) throws {
        let clip = ConceptClip.clip(for: concept)
        let run = try clip.run()
        #expect(run.output == clip.outputs)
        #expect(clip.sentences.count == run.steps)
        #expect(run.frames.count == clip.sentences.compactMap { $0 }.count)
        #expect((6...12.5).contains(run.frames.reduce(0) { $0 + $1.seconds }))
        #expect(run.frames.allSatisfy { !$0.sentence.contains("Write") })
    }

    @Test func everyLevelHasAClipAndSoDoesEveryWorld() {
        #expect(LevelCatalog.levels.allSatisfy { ConceptMap.byLevel[$0.id] != nil })
        for world in World.allCases {
            #expect(!LevelCatalog.levels(in: world).isEmpty)
        }
        #expect(Set(ConceptMap.byLevel.values) == Set(Concept.allCases))
    }

    @Test func ifAndLoopFramesShowTheAnswer() throws {
        let frames = try ConceptClip.clip(for: .whileLoop).run().frames
        #expect(frames.compactMap(\.answer) == [true, true, false])
    }
}
