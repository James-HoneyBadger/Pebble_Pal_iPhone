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
        app.buttons["Settings"].tap()
        app.buttons["Getting started"].tap()
        XCTAssertTrue(app.navigationBars["Getting started"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
        let pet = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Pet ")).firstMatch
        XCTAssertTrue(pet.exists)
        pet.tap()
        XCTAssertTrue(message.exists)
        tapVisible(app.buttons["careFeed"], in: app)
        app.buttons["Pebbles"].tap()
        XCTAssertTrue(app.buttons["petRock"].exists)
        tapVisible(app.buttons["carePolish"], in: app)
        let sleep = app.buttons["careSleep"]
        tapVisible(sleep, in: app)
        XCTAssertTrue(sleep.waitForExistence(timeout: 6))
        XCTAssertTrue(sleep.label.contains("Wake"))
        XCTAssertFalse(app.buttons["petRock"].isEnabled)
        for action in ["Feed", "Pet", "Polish", "Talk", "Walk", "Music"] {
            XCTAssertFalse(app.buttons["care" + action].exists)
        }
        XCTAssertFalse(app.buttons["homeOuting"].exists)
        XCTAssertFalse(app.buttons["careMore"].exists)
        XCTAssertFalse(app.buttons["Settings"].exists)
        XCTAssertFalse(app.buttons["Rename"].exists)
        XCTAssertFalse(app.tabBars.buttons["Outings"].isHittable)
        tapVisible(sleep, in: app)
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 6), "Wake must restore navigation")
        XCTAssertFalse(app.staticTexts["sleepingStatus"].exists)
        // At accessibility sizes the grid is taller than the viewport; prove Polish is reachable.
        let polish = app.buttons["carePolish"]
        for _ in 0..<4 where !polish.isHittable { app.swipeDown() }
        for _ in 0..<6 where !polish.isHittable { app.swipeUp() }
        XCTAssertTrue(polish.isHittable, "Wake must restore reachable care controls")
        app.tabBars.buttons["Style"].tap()
        XCTAssertTrue(app.navigationBars["Style"].exists)
        let hat = app.buttons["styleOption-Top Hat"]
        tapVisible(hat, in: app)
        XCTAssertEqual(hat.value as? String, "Selected")
        capture(app, named: "Pebble Pal 2 — Outfit studio")
        app.tabBars.buttons["Journal"].tap()
        XCTAssertTrue(app.navigationBars["Journal"].exists)
        app.tabBars.buttons["Outings"].tap()
        XCTAssertTrue(app.navigationBars["Expeditions"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.tabBars.buttons["Play"].exists)
        XCTAssertFalse(app.staticTexts["Rock, paper, scissors"].exists)
        XCTAssertFalse(app.staticTexts["Gem match"].exists)
        XCTAssertFalse(app.staticTexts["Pebble mosaic"].exists)
    }

    func testRenamePersistsAcrossLaunch() {
        let app = XCUIApplication()
        app.launch()
        app.buttons["Settings"].tap()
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
        XCTAssertEqual(start.label, "Location: Home")
        capture(app, named: "Pebble Pal 2 — First welcome")
        start.tap()
        app.buttons["Willow Creek"].tap()
        XCTAssertTrue(app.staticTexts["homeExpeditionProgress"].waitForExistence(timeout: 6))
        openExpeditions(in: app)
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
        XCTAssertEqual(resume.label, "Location: Willow Creek")
        XCTAssertTrue(app.staticTexts["homeExpeditionProgress"].waitForExistence(timeout: 5))
        openExpeditions(in: app)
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

    func testOutingChangesMainCompanionAndReturnsHome() {
        let app = XCUIApplication()
        app.launch()
        app.buttons["Settings"].tap()
        app.buttons["Reset pet"].firstMatch.tap()
        app.buttons["Reset pet"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Pet Rocky"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.staticTexts["Games with your pal"].exists)
        app.tabBars.buttons["Outings"].tap()
        tapVisible(app.buttons["expeditionTrail-cove"], in: app)
        XCTAssertTrue(app.staticTexts["homeExpeditionProgress"].waitForExistence(timeout: 6))
        let habitat = app.descendants(matching: .any)["homeHabitatContext"].firstMatch
        XCTAssertTrue(habitat.waitForExistence(timeout: 6))
        XCTAssertEqual(habitat.label, "Outing habitat: Driftwood Cove")
        let context = app.staticTexts["homeExpeditionContext"]
        XCTAssertTrue(context.waitForExistence(timeout: 6))
        let progress = app.staticTexts["homeExpeditionProgress"]
        XCTAssertTrue(progress.label.contains("Stop 1"))
        capture(app, named: "Outing visibly changes main habitat")
        tapVisible(app.buttons["homeExpeditionChoice-shells"], in: app)
        XCTAssertTrue(progress.label.contains("Stop 2"))
        XCTAssertTrue(progress.label.contains("5 supplies"))
        XCTAssertTrue(progress.label.contains("1 finds"))
        app.terminate()
        app.launch()
        XCTAssertTrue(progress.waitForExistence(timeout: 8))
        XCTAssertTrue(progress.label.contains("Stop 2"))
        XCTAssertEqual(habitat.label, "Outing habitat: Driftwood Cove")
        tapVisible(app.buttons["homeExpeditionReturn"], in: app)
        XCTAssertFalse(context.exists)
        XCTAssertEqual(habitat.label, "Habitat: Meadow")
        let keepsake = app.descendants(matching: .any)["homeKeepsake"].firstMatch
        XCTAssertTrue(keepsake.waitForExistence(timeout: 6))
        XCTAssertEqual(keepsake.label, "On display: Pearl shell")
        app.tabBars.buttons["Journal"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["trophy-firstFind"].firstMatch.exists)
        XCTAssertFalse(app.staticTexts["Game champion"].exists)
        XCTAssertFalse(app.staticTexts["Games with your pal"].exists)
    }

    func testHomeLocationSwitchPreservesFinds() {
        let app = XCUIApplication()
        app.launch()
        let settings = app.buttons["Settings"].firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 10), "Home must have awake navigation")
        settings.tap()
        let reset = app.buttons["Reset pet"].firstMatch
        for _ in 0..<5 where !reset.isHittable { app.swipeUp() }
        XCTAssertTrue(reset.isHittable, "Settings reset must be reachable at every text size")
        reset.tap()
        XCTAssertTrue(reset.waitForExistence(timeout: 6))
        reset.tap()
        XCTAssertTrue(app.buttons["Pet Rocky"].waitForExistence(timeout: 8))
        let location = app.buttons["homeOuting"]
        tapVisible(location, in: app)
        app.buttons["Driftwood Cove"].tap()
        XCTAssertTrue(app.staticTexts["homeExpeditionProgress"].waitForExistence(timeout: 8))
        XCTAssertEqual(location.label, "Location: Driftwood Cove")
        tapVisible(app.buttons["homeExpeditionChoice-shells"], in: app)
        XCTAssertTrue(app.staticTexts["homeExpeditionProgress"].label.contains("1 finds"))
        // Switching is explicit; the prior find must survive.
        for _ in 0..<4 where !location.isHittable { app.swipeDown() }
        XCTAssertTrue(location.isHittable)
        location.tap()
        app.buttons["Finish here and go to Willow Creek"].tap()
        XCTAssertTrue(app.staticTexts["homeExpeditionProgress"].waitForExistence(timeout: 8))
        XCTAssertEqual(location.label, "Location: Willow Creek")
        XCTAssertTrue(app.staticTexts["homeExpeditionProgress"].label.contains("Stop 1"))
        let keepsake = app.descendants(matching:.any)["homeKeepsake"].firstMatch
        XCTAssertTrue(keepsake.waitForExistence(timeout: 8))
        XCTAssertEqual(keepsake.label, "On display: Pearl shell")
        app.terminate(); app.launch()
        XCTAssertTrue(location.waitForExistence(timeout: 8))
        XCTAssertEqual(location.label, "Location: Willow Creek")
        XCTAssertEqual(keepsake.label, "On display: Pearl shell")
    }

    func testNearbyIsOptInAndDoesNotAlterPet() {
        let app = XCUIApplication()
        app.launch()
        let pet = app.buttons["petRock"].firstMatch
        XCTAssertTrue(pet.waitForExistence(timeout: 8))
        let original = pet.label
        app.tabBars.buttons["Outings"].tap()
        tapVisible(app.buttons["nearbyPals"], in: app)
        XCTAssertTrue(app.navigationBars["Nearby pals"].waitForExistence(timeout: 6))
        for control in ["nearbyHost", "nearbyJoin"] {
            let button = app.buttons[control]
            for _ in 0..<4 where !button.isHittable { app.swipeUp() }
            XCTAssertTrue(button.isHittable, "\(control) must be reachable at every text size")
        }
        XCTAssertFalse(app.buttons["End visit"].exists)
        app.buttons["Done"].tap()
        let home = app.tabBars.buttons["My Pal"]
        XCTAssertEqual(XCTWaiter.wait(for:[XCTNSPredicateExpectation(predicate:NSPredicate(format:"hittable == true"), object:home)],timeout:10), .completed)
        home.tap()
        XCTAssertTrue(pet.waitForExistence(timeout: 10))
        XCTAssertEqual(pet.label, original)
        app.terminate(); app.launch()
        XCTAssertTrue(pet.waitForExistence(timeout: 8))
        XCTAssertEqual(pet.label, original)
    }

    private func openExpeditions(in app: XCUIApplication) {
        app.tabBars.buttons["Outings"].tap()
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
