import XCTest

final class ScreensUITests: UITestCase {
    /// Ids in playing order.
    private let ids = [1, 2, 14, 3, 4, 5, 15, 6, 7, 8, 9, 16, 17, 10, 11, 12, 18, 19, 20, 13]

    func testEveryLevelOpensAndRunsCanBeLeft() {
        launch(["-solved", "20", "-skip-intros"])
        openMap()
        for (index, id) in ids.enumerated() {
            openLevel(id)
            XCTAssertEqual(app.state, .runningForeground)
            if [14, 16, 18, 20].contains(id) {
                // Leave in the middle of a run.
                tap("Run")
                pause(1)
                shot("level-\(index + 1)-running")
            } else if [1, 7, 13].contains(id) {
                shot("level-\(index + 1)")
            }
            tap("Back")
            wait(app.staticTexts["Adventure Map"])
        }
        XCTAssertEqual(app.state, .runningForeground)
    }

    func testIntrosShowMeEndingAndStartOver() {
        launch(["-solved", "20"])
        openMap()
        for world in 1...5 {
            let button = wait(element("intro-\(world)"))
            scrollIntoView(button)
            button.tap()
            var scene = 0
            repeat {
                wait(element("intro-text"))
                pause(2)
                shot("intro-\(world)-\(scene)")
                scene += 1
                let last = element("next-intro").label == "Play"
                element("next-intro").tap()
                if last { break }
            } while scene < 8
            wait(app.staticTexts["Adventure Map"])
        }

        // The clip opens by itself the first time, and again from "Show me".
        openLevel(16)
        wait(element("clip-sentence"))
        pause(1)
        shot("clip")
        tap("Got it")
        tap("Show me")
        wait(element("clip-sentence"))
        tap("Close")
        XCTAssertTrue(element("clip-sentence").waitForNonExistence(timeout: 5))
        tap("Back")

        let ending = app.buttons["Ending"]
        wait(ending).tap()
        wait(app.staticTexts["You did it!"])
        pause(3)
        shot("ending")
        tap("Back to the map")
        wait(app.staticTexts["Adventure Map"])
        tap("Back")

        tap("Start over")
        tap("Erase my stars")
        wait(app.buttons["Play"])
        XCTAssertFalse(app.buttons["Start over"].exists)
        openMap()
        XCTAssertFalse(app.buttons["Ending"].exists)
        wait(element("level-1")).tap()
        wait(element("intro-text"))
        element("skip-intro").tap()
        wait(element("question"))
    }
}
