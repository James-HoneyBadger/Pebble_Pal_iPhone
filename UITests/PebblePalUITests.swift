import XCTest

final class PebblePalUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    func testCareAndExistingNavigation() {
        let app = XCUIApplication()
        app.launch()
        let message = app.staticTexts["petMessage"]
        XCTAssertTrue(message.waitForExistence(timeout: 15))
        let pet = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Pet ")).firstMatch
        XCTAssertTrue(pet.exists)
        pet.tap()
        XCTAssertTrue(message.exists)
        app.tabBars.buttons["Style"].tap()
        XCTAssertTrue(app.navigationBars["Style"].exists)
        app.tabBars.buttons["Journal"].tap()
        XCTAssertTrue(app.navigationBars["Journal"].exists)
        app.tabBars.buttons["Play"].tap()
        XCTAssertTrue(app.navigationBars["Play"].exists)
    }

    func testRenamePersistsAcrossLaunch() {
        let app = XCUIApplication()
        app.launch()
        let rename = app.buttons["Rename"].firstMatch
        XCTAssertTrue(rename.waitForExistence(timeout: 15))
        rename.tap()
        let field = app.alerts.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        if let value = field.value as? String, value != field.placeholderValue {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: value.count))
        }
        field.typeText("Basalt")
        app.alerts.buttons["Save"].tap()
        XCTAssertTrue(app.buttons["Pet Basalt"].waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["Pet Basalt"].waitForExistence(timeout: 10))
    }
}
