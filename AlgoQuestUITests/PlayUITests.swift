import XCTest

final class PlayUITests: UITestCase {
    func testFreshStartToSecondLevel() {
        launch()
        wait(app.buttons["Play"])
        shot("menu")
        openMap()
        pause(1)
        shot("map")
        wait(element("level-1")).tap()

        wait(element("intro-text"))
        shot("intro")
        // Next up to the scene with the drag.
        for _ in 0..<3 { element("next-intro").tap(); pause(0.3) }
        let item = wait(element("Drag item").exists ? element("Drag item") : app.otherElements["Drag item"])
        pause(1.5)
        shot("intro-drag")
        dragIntroItem(item, from: CGPoint(x: 90, y: 100), to: CGPoint(x: 250, y: 100))
        XCTAssertTrue(app.descendants(matching: .any)["Drag item"].waitForNonExistence(timeout: 5), "intro drag not accepted")
        element("next-intro").tap()
        pause(0.3)
        element("next-intro").tap()

        wait(element("question"))
        pause(1.5)
        shot("play")
        addBlock("Output", at: "slot-main-0")
        shot("editor")
        words("Hello")
        XCTAssertEqual(app.textFields["field-What should I say?"].value as? String, "\"Hello\"")
        done()
        XCTAssertEqual(elements("block-Output").count, 1)
        shot("play-block")
        runAndWin()
        shot("win")
        tap("Next level")
        wait(element("question"))
        XCTAssertTrue(app.staticTexts["2. One, Two, Three"].exists)
    }

    /// The canvas is 440 by 220, centred on the screen and standing on its bottom edge.
    private func dragIntroItem(_ item: XCUIElement, from home: CGPoint, to target: CGPoint) {
        let next = element("next-intro").frame
        let screen = app.frame
        let height = screen.maxY - next.maxY - 4
        let scale = min(screen.width / 440, height / 220)
        func place(_ p: CGPoint) -> CGPoint {
            CGPoint(x: screen.midX + (p.x - 220) * scale, y: screen.maxY - (220 - p.y) * scale)
        }
        drag(from: place(home), to: place(target))
    }

    func testEditingByDragging() {
        launch(["-solved", "1", "-skip-intros"])
        openMap()
        openLevel(2)

        // A tapped toolbox block only shows how to add one.
        element("tool-Output").tap()
        wait(app.staticTexts["Drag me to the arrow!"], 3)
        XCTAssertEqual(elements("block-Output").count, 0)

        // A drop outside the flowchart adds nothing.
        drag(from: center(element("tool-Output")), to: CGPoint(x: app.frame.maxX - 80, y: app.frame.maxY - 60))
        pause(1)
        XCTAssertEqual(elements("block-Output").count, 0)
        XCTAssertFalse(app.navigationBars["Output"].exists)

        addBlock("Output", at: "slot-main-0")
        fill("What should I say?", "1")
        done()
        addBlock("Output", at: "slot-main-1")
        fill("What should I say?", "2")
        done()
        XCTAssertEqual(order(), ["1", "2"])

        // Move the second block to the top.
        drop(block("2"), on: "slot-main-0")
        pause(0.5)
        XCTAssertEqual(order(), ["2", "1"])

        tap("Undo")
        pause(0.3)
        XCTAssertEqual(order(), ["1", "2"])
        tap("Redo")
        pause(0.3)
        XCTAssertEqual(order(), ["2", "1"])

        drag(from: center(block("1")), to: trashPoint)
        pause(0.5)
        XCTAssertEqual(order(), ["2"])
        tap("Undo")
        pause(0.3)
        XCTAssertEqual(order(), ["2", "1"])

        // Letting a block go far from any arrow leaves it where it was.
        drag(from: center(block("1")), to: CGPoint(x: app.frame.maxX - 80, y: app.frame.maxY - 60))
        pause(1)
        XCTAssertEqual(order(), ["2", "1"])

        // Delete from the settings window.
        block("2").tap()
        tap("Delete block")
        pause(0.8)
        XCTAssertEqual(order(), ["1"])
    }

    private func block(_ value: String) -> XCUIElement {
        app.descendants(matching: .any)["Output: Output \(value)"].firstMatch
    }

    /// The Output values from top to bottom.
    private func order() -> [String] {
        elements("block-Output").allElementsBoundByIndex
            .sorted { $0.frame.minY < $1.frame.minY }
            .map { String($0.label.split(separator: " ").last ?? "") }
    }

    func testWrongAnswerThenIf() {
        // Level id 7 is the ninth in playing order.
        launch(["-solved", "8", "-skip-intros"])
        openMap()
        openLevel(7)

        tap("Run")
        pause(0.5)
        XCTAssertTrue(speech.contains("empty"), speech)

        zoomOut(2)
        addBlock("Declare", at: "slot-main-0")
        fill("Variable name", "coins")
        done()
        addBlock("Input", at: "slot-main-1")
        fill("Variable", "coins")
        done()
        addBlock("If", at: "slot-main-2")
        fill("Question", "coins >= 10")
        done()
        addBlock("Output", at: "slot-inner-0")
        words("Closed")
        done()
        addBlock("Output", at: "slot-otherwise-0")
        words("Closed")
        done()
        shot("if-blocks")

        // The True branch is wrong.
        tap("Run")
        let complaint = NSPredicate(format: "label CONTAINS 'expected'")
        wait(app.staticTexts.matching(complaint).firstMatch, 15)
        shot("wrong-answer")

        elements("block-Output").allElementsBoundByIndex.max { $0.frame.midX < $1.frame.midX }?.tap()
        let box = wait(app.textFields["field-What should I say?"])
        box.coordinate(withNormalizedOffset: CGVector(dx: 0.99, dy: 0.5)).tap()
        box.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + "\"Open\"")
        done()
        runAndWin()
        shot("win-if")
    }

    func testLoopFixItAndStarPiece() {
        launch(["-solved", "3", "-skip-intros"])
        openMap()
        openLevel(3)
        addBlock("Output", at: "slot-main-0")
        fill("What should I say?", "5 + 3")
        done()
        addBlock("Output", at: "slot-main-1")
        fill("What should I say?", "6 * 4")
        done()
        runAndWin()
        wait(app.staticTexts["Star piece found!"])
        shot("win-star-piece")
        tap("Map")
        wait(app.staticTexts["Adventure Map"])

        launch(["-solved", "13", "-skip-intros"])
        openMap()
        openLevel(10)
        addBlock("For", at: "slot-main-0")
        fill("Counter", "i")
        fill("To", "5")
        done()
        addBlock("Output", at: "slot-inner-0")
        fill("What should I say?", "i")
        done()
        shot("loop-blocks")
        runAndWin()

        launch(["-solved", "11", "-skip-intros"])
        openMap()
        openLevel(16)
        zoomOut(1)
        element("block-If").tap()
        tap("OR")
        XCTAssertEqual(app.textFields["field-Question"].value as? String, "age < 6 OR age > 60")
        shot("editor-chips")
        done()
        runAndWin()
    }
}
