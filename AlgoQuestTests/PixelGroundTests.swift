import Foundation
import Testing
@testable import AlgoQuest

@MainActor
struct PixelGroundTests {
    @Test func unusualLayoutSizesDoNotCrash() {
        #expect(PixelGround.tileCount(width: 0, height: 0) == 0)
        #expect(PixelGround.tileCount(width: 100, height: 0) == 0)
        #expect(PixelGround.tileCount(width: .infinity, height: 48) == 0)
        #expect(PixelGround.tileCount(width: .nan, height: 48) == 0)
        #expect(PixelGround.tileCount(width: -20, height: 48) == 0)
        #expect(PixelGround.tileCount(width: 480, height: 48) == 11)
    }
}
