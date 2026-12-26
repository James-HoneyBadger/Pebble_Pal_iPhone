import XCTest

final class SpatialSmokeTests: XCTestCase {
    func testCareAndSpatialHabitat() throws {
        let app=XCUIApplication()
        app.launch()
        let care=app.buttons["visionPet"]
        XCTAssertTrue(care.waitForExistence(timeout:20))
        care.tap()
        let message=app.staticTexts["visionMessage"]
        XCTAssertTrue(message.waitForExistence(timeout:5))
        XCTAssertTrue(message.label.contains("favorite human"))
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
