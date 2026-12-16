import XCTest

final class TicTacToeUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 15))
    }

    override func tearDownWithError() throws {
        app?.terminate()
        app = nil
    }

    // MARK: - Helpers

    private func expectStatus(
        _ expected: String,
        timeout: TimeInterval = 3,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let title = app.staticTexts["status-title"]
        let predicate = NSPredicate(format: "label == %@", expected)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: title)
        let result = XCTWaiter.wait(for: [expectation], timeout: timeout)
        XCTAssertEqual(
            result,
            .completed,
            "Expected status \"\(expected)\" but found \"\(title.label)\"",
            file: file,
            line: line
        )
    }

    private func tapCell(_ index: Int) {
        let cell = app.buttons["cell-\(index)"]
        XCTAssertTrue(cell.waitForExistence(timeout: 3))
        cell.tap()
    }

    private func tapMode(_ mode: String) {
        let button = app.buttons["mode-\(mode)"]
        scrollUpUntilHittable(button)
        button.tap()
    }

    private func scrollUpUntilHittable(_ element: XCUIElement) {
        var attempts = 0
        while !element.isHittable, attempts < 4 {
            app.swipeUp()
            attempts += 1
        }
    }

    private func scrollToBoard() {
        var attempts = 0
        while !app.buttons["cell-0"].isHittable, attempts < 4 {
            app.swipeDown()
            attempts += 1
        }
    }

    private func attachScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    // MARK: - Tests

    func testFriendsWinCelebrationAndNextRound() {
        expectStatus("Your turn")
        attachScreenshot("friends-01-launch")

        tapMode("friends")
        scrollToBoard()
        expectStatus("X's turn")
        XCTAssertEqual(app.buttons["cell-0"].label, "Row 1, column 1, empty")

        for index in [0, 3, 1, 4] {
            tapCell(index)
        }
        expectStatus("X's turn")
        XCTAssertEqual(app.buttons["cell-0"].label, "Row 1, column 1, X")
        XCTAssertEqual(app.buttons["cell-3"].label, "Row 2, column 1, O")
        XCTAssertEqual(app.buttons["cell-1"].label, "Row 1, column 2, X")
        XCTAssertEqual(app.buttons["cell-4"].label, "Row 2, column 2, O")

        tapCell(2)
        expectStatus("Player 1 wins!")
        XCTAssertEqual(app.buttons["cell-2"].label, "Row 1, column 3, X")
        XCTAssertEqual(
            app.descendants(matching: .any)["score-x"].label,
            "Player 1, X, 1"
        )

        attachScreenshot("friends-02-win")

        app.buttons["new-round"].tap()
        expectStatus("O's turn")
        XCTAssertEqual(app.buttons["cell-0"].label, "Row 1, column 1, empty")
        XCTAssertEqual(app.buttons["cell-2"].label, "Row 1, column 3, empty")
        attachScreenshot("friends-03-next-round")
    }

    func testComputerReplyAndSettings() {
        expectStatus("Your turn")

        tapCell(4)
        XCTAssertEqual(app.buttons["cell-4"].label, "Row 2, column 2, X")

        let oCell = app.buttons
            .matching(NSPredicate(format: "label ENDSWITH %@", ", O"))
            .firstMatch
        XCTAssertTrue(oCell.waitForExistence(timeout: 5), "Computer should answer with an O")
        expectStatus("Your turn")
        attachScreenshot("computer-01-reply")

        let unbeatable = app.buttons["difficulty-unbeatable"]
        scrollUpUntilHittable(unbeatable)
        XCTAssertTrue(unbeatable.exists)
        unbeatable.tap()
        XCTAssertTrue(unbeatable.isSelected)
        attachScreenshot("computer-02-unbeatable")

        tapMode("friends")
        expectStatus("X's turn")
        XCTAssertFalse(app.buttons["difficulty-unbeatable"].exists)

        scrollToBoard()
        let sound = app.buttons["sound-toggle"]
        let soundBefore = sound.value as? String
        sound.tap()
        XCTAssertNotEqual(sound.value as? String, soundBefore)

        let appearance = app.buttons["appearance-toggle"]
        let appearanceBefore = appearance.label
        appearance.tap()
        let changed = NSPredicate(format: "label != %@", appearanceBefore)
        let expectation = XCTNSPredicateExpectation(predicate: changed, object: appearance)
        XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 3), .completed)

        attachScreenshot("computer-03-settings")
    }
}
