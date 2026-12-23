import XCTest

/// Helpers that use the app the way a child does: taps and real drags.
@MainActor
class UITestCase: XCTestCase {
    var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
    }

    func launch(_ arguments: [String] = []) {
        app = XCUIApplication()
        app.launchArguments = ["-uitest"] + arguments
        app.launch()
    }

    var device: String { UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone" }

    func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "\(device)-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    func elements(_ identifier: String) -> XCUIElementQuery {
        app.descendants(matching: .any).matching(identifier: identifier)
    }

    @discardableResult
    func wait(_ element: XCUIElement, _ seconds: Double = 8, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        XCTAssertTrue(element.waitForExistence(timeout: seconds), "missing \(element)", file: file, line: line)
        return element
    }

    func tap(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
        wait(app.buttons[label].firstMatch, file: file, line: line).tap()
    }

    func pause(_ seconds: Double) {
        _ = XCTWaiter.wait(for: [expectation(description: "pause")], timeout: seconds)
    }

    // MARK: Navigation

    func openMap() {
        let play = app.buttons.matching(NSPredicate(format: "label IN {'Play', 'Continue'}")).firstMatch
        wait(play).tap()
        wait(app.staticTexts["Adventure Map"])
    }

    /// Scrolls the map sideways until the level can be tapped.
    func openLevel(_ id: Int) {
        let card = wait(element("level-\(id)"))
        scrollIntoView(card)
        card.tap()
        wait(element("question"))
    }

    func scrollIntoView(_ target: XCUIElement) {
        let width = app.frame.width
        for _ in 0..<14 {
            let x = target.frame.midX
            if x > 60, x < width - 60 { return }
            // At most half a screen at a time, so nothing is jumped over.
            let distance = min(max(x - width / 2, -width * 0.4), width * 0.4)
            let from = point(width / 2 + distance / 2, app.frame.height * 0.55)
            from.press(forDuration: 0.05, thenDragTo: point(width / 2 - distance / 2, app.frame.height * 0.55),
                       withVelocity: .slow, thenHoldForDuration: 0.2)
        }
    }

    // MARK: Dragging

    func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
    }

    func center(_ element: XCUIElement) -> CGPoint {
        CGPoint(x: element.frame.midX, y: element.frame.midY)
    }

    func drag(from: CGPoint, to: CGPoint) {
        point(from.x, from.y).press(forDuration: 0.1, thenDragTo: point(to.x, to.y), withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    /// The dragged block floats a little above the finger.
    func drop(_ source: XCUIElement, on slot: String) {
        let target = center(wait(element(slot)))
        drag(from: center(wait(source)), to: CGPoint(x: target.x, y: target.y + 28))
    }

    func addBlock(_ type: String, at slot: String) {
        drop(element("tool-\(type)"), on: slot)
        wait(app.navigationBars[type])
    }

    func zoomOut(_ times: Int) {
        for _ in 0..<times { tap("Zoom out") }
        pause(0.4)
    }

    /// Where the trash sits: the bottom left of the workspace, level with the zoom buttons.
    var trashPoint: CGPoint {
        let tool = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'tool-'")).firstMatch
        return CGPoint(x: tool.frame.maxX + 90, y: app.buttons["Zoom out"].frame.midY)
    }

    // MARK: Block editor

    func fill(_ field: String, _ text: String) {
        let box = wait(app.textFields["field-\(field)"])
        box.tap()
        box.typeText(text)
    }

    func words(_ text: String) {
        tap("Words")
        let alert = wait(app.alerts["Type your words"])
        let box = alert.textFields.firstMatch
        box.tap()
        box.typeText(text)
        alert.buttons["Add"].tap()
    }

    func done() {
        let button = app.navigationBars.buttons["Done"]
        wait(button).tap()
        XCTAssertTrue(button.waitForNonExistence(timeout: 5))
    }

    // MARK: Running

    var speech: String { element("speech").label }

    func runAndWin(file: StaticString = #filePath, line: UInt = #line) {
        tap("Run")
        let won = app.staticTexts["Great job!"].waitForExistence(timeout: 40)
        XCTAssertTrue(won, "no win, Bolt says: \(element("speech").exists ? speech : "-")", file: file, line: line)
        // The win screen fades in after the robot reaches the door.
        pause(3)
    }
}
