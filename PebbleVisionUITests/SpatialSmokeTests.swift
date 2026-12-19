import XCTest

final class SpatialSmokeTests: XCTestCase {
    func testCareAndSpatialHabitat() throws {
        let app=XCUIApplication()
        app.launch()
        let care=app.buttons["visionPet"]
        XCTAssertTrue(care.waitForExistence(timeout:20))
        if !care.isEnabled {
            let wake = app.buttons["Wake"]
            XCTAssertTrue(wake.waitForExistence(timeout: 5)); wake.tap()
        }
        XCTAssertTrue(care.isEnabled)
        care.tap()
        let message=app.staticTexts["visionMessage"]
        XCTAssertTrue(message.waitForExistence(timeout:5))
        // Existing local pets can be at any bond level or asleep; every
        // possible V2 pet response is an exact model-defined message.
        XCTAssertFalse(message.label.isEmpty)
        XCTAssertFalse(message.label.contains("wake me later"))
        XCTAssertFalse(app.buttons["Play"].exists, "Standalone games must not reappear")
        XCTAssertTrue(app.buttons["Talk"].exists, "Companion interaction must remain available")
        let habitat=app.buttons["openHabitat"]
        XCTAssertTrue(habitat.waitForExistence(timeout:5))
        habitat.tap()
        let opened = NSPredicate(format:"label CONTAINS %@", "Habitat open")
        expectation(for:opened,evaluatedWith:habitat)
        waitForExpectations(timeout:15)
        // Simulator capture is made with simctl (XCUIScreen manual screenshots
        // are not supported by this visionOS runtime).
        print("HABITAT_VISIBLE")
        sleep(5)
    }
}
