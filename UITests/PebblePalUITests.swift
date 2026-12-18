import XCTest

final class PebblePalUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = false }

    func testAudioControlsAreIndependent() {
        let app = XCUIApplication()
        app.launch()
        let settings = app.buttons["Settings"].firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 10))
        settings.tap()
        let turnOn = app.buttons["Turn ambient music on"]
        let turnOff = app.buttons["Turn ambient music off"]
        if turnOff.exists {
            turnOff.tap()
            settings.tap()
        }
        XCTAssertTrue(turnOn.waitForExistence(timeout: 5))
        turnOn.tap()
        settings.tap()
        XCTAssertTrue(turnOff.waitForExistence(timeout: 5))
        let effectsOn = app.buttons["Turn sound effects on"]
        let effectsOff = app.buttons["Turn sound effects off"]
        let startedOn = effectsOff.exists
        (startedOn ? effectsOff : effectsOn).tap()
        settings.tap()
        XCTAssertTrue((startedOn ? effectsOn : effectsOff).waitForExistence(timeout: 5))
        XCTAssertTrue(turnOff.exists, "Changing sound effects must not change ambient music")
        (startedOn ? effectsOn : effectsOff).tap()
        settings.tap()
        turnOff.tap()
        settings.tap()
        XCTAssertTrue(turnOn.exists)
    }

    func testCareAndExistingNavigation() {
        let app = XCUIApplication()
        app.launch()
        let message = app.staticTexts["petMessage"]
        XCTAssertTrue(message.waitForExistence(timeout: 15))
        app.buttons["homeHelp"].tap()
        XCTAssertTrue(app.navigationBars["How to play"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
        let pet = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Pet ")).firstMatch
        XCTAssertTrue(pet.exists)
        pet.tap()
        XCTAssertTrue(message.exists)
        tapVisible(app.buttons["carePolish"], in: app)
        let sleep = app.buttons["careSleep"]
        tapVisible(sleep, in: app)
        XCTAssertTrue(sleep.label.contains("Wake"))
        sleep.tap()
        XCTAssertTrue(sleep.label.contains("Sleep"))
        app.tabBars.buttons["Style"].tap()
        XCTAssertTrue(app.navigationBars["Style"].exists)
        let hat = app.buttons["styleOption-Top Hat"]
        tapVisible(hat, in: app)
        XCTAssertEqual(hat.value as? String, "Selected")
        capture(app, named: "Pebble Pal 2 — Outfit studio")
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
        // This runs only on an isolated test install, not a user's save.
        let settings = app.buttons["Settings"].firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 10))
        settings.tap()
        let reset = app.buttons["Reset pet"].firstMatch
        XCTAssertTrue(reset.waitForExistence(timeout: 5))
        reset.tap()
        let confirm = app.buttons["Reset pet"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.buttons["Pet Rocky"].waitForExistence(timeout: 6))
        let start = app.buttons["homeOuting"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        XCTAssertEqual(start.label, "Find your first keepsake")
        capture(app, named: "Pebble Pal 2 — First welcome")
        start.tap()
        XCTAssertTrue(app.navigationBars["Expeditions"].waitForExistence(timeout: 6))
        let choice = app.buttons["expeditionChoice-bridge"]
        XCTAssertTrue(choice.isHittable, "The first trail choice should be visible without scrolling")
        let hint = app.buttons["expeditionHintButton"]
        XCTAssertTrue(hint.exists)
        hint.tap()
        XCTAssertTrue(app.descendants(matching: .any)["expeditionHintText"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["expeditionProgress"].label.contains("Stop 1"))
        hint.tap()
        XCTAssertFalse(app.descendants(matching: .any)["expeditionHintText"].firstMatch.exists)
        choice.tap()
        XCTAssertTrue(app.staticTexts["expeditionProgress"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["expeditionProgress"].label.contains("Stop 2"))
        capture(app, named: "Pebble Pal 2 — Willow Creek")
        app.terminate()
        app.launch()
        let resume = app.buttons["homeOuting"]
        XCTAssertTrue(resume.waitForExistence(timeout: 6))
        XCTAssertEqual(resume.label, "Continue your outing")
        resume.tap()
        XCTAssertTrue(app.staticTexts["expeditionProgress"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["expeditionProgress"].label.contains("Stop 2"))

        for key in ["reeds", "rest", "bend"] {
            tapVisible(app.buttons["expeditionChoice-\(key)"], in: app)
        }
        let report = app.descendants(matching: .any)["expeditionReport"].firstMatch
        XCTAssertTrue(report.waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["newTrailStamp-curious"].firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any)["newTrailStamp-farthest"].firstMatch.exists)
        tapVisible(app.buttons["expeditionCollection"], in: app)
        let specimen = app.descendants(matching: .any)["expeditionSpecimen-riverGlass"].firstMatch
        for _ in 0..<4 where !specimen.isHittable { app.swipeUp() }
        XCTAssertTrue(specimen.exists)
        tapVisible(app.buttons["displaySpecimen-riverGlass"], in: app)
        capture(app, named: "Pebble Pal 2 — Field cabinet")
        if app.buttons["Done"].exists {
            app.buttons["Done"].tap()
        } else {
            app.swipeDown()
        }
        app.tabBars.buttons["My Pal"].tap()
        let keepsake = app.descendants(matching: .any)["homeKeepsake"].firstMatch
        XCTAssertTrue(keepsake.waitForExistence(timeout: 6))
        XCTAssertEqual(keepsake.label, "On display: River glass")
        app.terminate()
        app.launch()
        XCTAssertTrue(keepsake.waitForExistence(timeout: 6))
        XCTAssertEqual(keepsake.label, "On display: River glass")
        capture(app, named: "Pebble Pal 2 — Home with a keepsake")
    }

#if DEBUG
    func testUnlockedVisitIsNotSaved() {
        let app = XCUIApplication()
        app.launch()
        let normal = app.buttons["petRock"].firstMatch
        XCTAssertTrue(normal.waitForExistence(timeout: 8))
        let originalLabel = normal.label
        let hidden = app.staticTexts["fieldNotesTitle"].firstMatch
        XCTAssertTrue(hidden.exists)
        hidden.press(forDuration: 3.5)
        let message = app.staticTexts["petMessage"]
        XCTAssertTrue(message.label.contains("Everything is unlocked"))
        app.tabBars.buttons["Style"].tap()
        let crystal = app.buttons["styleOption-Crystal"]
        tapVisible(crystal, in: app)
        XCTAssertEqual(crystal.value as? String, "Selected")
        let beach = app.buttons["styleOption-Beach"]
        tapVisible(beach, in: app)
        XCTAssertEqual(beach.value as? String, "Selected")
        app.tabBars.buttons["My Pal"].tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Habitat: Beach")).firstMatch.waitForExistence(timeout: 5))
        app.terminate()
        app.launch()
        XCTAssertTrue(normal.waitForExistence(timeout: 10))
        XCTAssertEqual(normal.label, originalLabel)
        XCTAssertFalse(message.label.contains("Everything is unlocked"))
        app.tabBars.buttons["Style"].tap()
        for _ in 0..<4 where !crystal.isHittable { app.swipeUp() }
        XCTAssertNotEqual(crystal.value as? String, "Selected")
    }
#endif

    func testMosaicCanResumeAndComplete() {
        let app = XCUIApplication()
        app.launch()
        func open() {
            app.tabBars.buttons["Play"].tap()
            tapVisible(app.descendants(matching: .any)["openMosaic"].firstMatch, in: app)
            XCTAssertTrue(app.navigationBars["Pebble mosaic"].waitForExistence(timeout: 8))
        }
        open()
        tapVisible(app.buttons["mosaicNew"], in: app)
        let firstCell = app.buttons["mosaicCell-0-0"]
        XCTAssertTrue(firstCell.waitForExistence(timeout: 5))
        // Select a target stone, then relaunch before completing the board.
        var targets: [(Int, Int)] = []
        for row in 0..<3 {
            for col in 0..<2 {
                let ref = app.descendants(matching: .any)["mosaicReference-\(row)-\(col)"].firstMatch
                XCTAssertTrue(ref.exists)
                if ref.label.hasSuffix("Stone") { targets.append((row, col)) }
            }
        }
        XCTAssertGreaterThan(targets.count, 1)
        let first = targets.removeFirst()
        let selected = app.buttons["mosaicCell-\(first.0)-\(first.1)"]
        tapVisible(selected, in: app)
        XCTAssertEqual(selected.value as? String, "Stone")
        app.terminate()
        app.launch()
        open()
        XCTAssertEqual(selected.value as? String, "Stone")
        for (row, col) in targets {
            tapVisible(app.buttons["mosaicCell-\(row)-\(col)"], in: app)
        }
        let done = app.descendants(matching: .any)["mosaicComplete"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["mosaicCount"].label, "1 patterns finished")
        capture(app, named: "Pebble Pal 2 — Mosaic")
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
