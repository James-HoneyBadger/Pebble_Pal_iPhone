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
    func testExpeditionResumesAndKeepsFinds() {
        let app = XCUIApplication()
        app.launch()
        openExpeditions(in: app)
        let start = app.buttons["expeditionTrail-creek"]
        tapVisible(start, in: app)
        tapVisible(app.buttons["expeditionChoice-bridge"], in: app)
        XCTAssertTrue(app.staticTexts["expeditionProgress"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["expeditionProgress"].label.contains("Stop 2"))
        capture(app, named: "Pebble Pal 2 — Willow Creek")
        app.terminate()
        app.launch()
        openExpeditions(in: app)
        XCTAssertTrue(app.staticTexts["expeditionProgress"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["expeditionProgress"].label.contains("Stop 2"))

        for key in ["reeds", "rest", "bend"] {
            tapVisible(app.buttons["expeditionChoice-\(key)"], in: app)
        }
        let report = app.descendants(matching: .any)["expeditionReport"].firstMatch
        XCTAssertTrue(report.waitForExistence(timeout: 5))
        tapVisible(app.buttons["expeditionCollection"], in: app)
        let specimen = app.descendants(matching: .any)["expeditionSpecimen-riverGlass"].firstMatch
        for _ in 0..<4 where !specimen.isHittable { app.swipeUp() }
        XCTAssertTrue(specimen.exists)
        capture(app, named: "Pebble Pal 2 — Field cabinet")
        if app.buttons["Done"].exists {
            app.buttons["Done"].tap()
        } else {
            app.swipeDown()
        }
        app.tabBars.buttons["My Pal"].tap()
        let keepsake = app.descendants(matching: .any)["homeKeepsake"].firstMatch
        XCTAssertTrue(keepsake.waitForExistence(timeout: 6))
        capture(app, named: "Pebble Pal 2 — Home with a keepsake")
    }

    private func openExpeditions(in app: XCUIApplication) {
        app.tabBars.buttons["Play"].tap()
        let entry = app.descendants(matching: .any)["openExpeditions"].firstMatch
        if entry.exists { tapVisible(entry, in: app) }
        XCTAssertTrue(app.navigationBars["Expeditions"].waitForExistence(timeout: 6))
    }

    private func tapVisible(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<4 where !element.isHittable { app.swipeUp() }
        XCTAssertTrue(element.isHittable, "Expected a visible control: \(element)")
        element.tap()
    }

    private func capture(_ app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
