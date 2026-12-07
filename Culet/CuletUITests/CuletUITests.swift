import XCTest

final class CuletUITests: XCTestCase {
    @MainActor
    func testWebParitySurfaces() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["occasion-network"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Session"].tap()
        XCTAssertTrue(app.buttons["Find your occasion"].waitForExistence(timeout: 5))
        capture("Web-Parity-Session-Empty")
        app.tabBars.buttons["Home"].tap()
        app.buttons["occasion-network"].tap()
        app.buttons["open-prompt-library"].tap()
        let back = app.buttons["library-back"]
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["generate-prompts"].label.contains("Generate Prompts"))
        capture("Web-Parity-Prompt-Library")
        let initialY = back.frame.minY
        app.swipeUp()
        XCTAssertTrue(!back.exists || back.frame.maxY < initialY,
                      "The library header must scroll with the content")
        capture("Web-Parity-Library-Scrolled")
        for _ in 0..<6 {
            if back.isHittable { break }
            app.swipeDown()
        }
        XCTAssertTrue(back.isHittable)
        back.tap()
        XCTAssertTrue(app.buttons["open-prompt-library"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testPersonalPromptGuidanceSheet() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["occasion-network"].waitForExistence(timeout: 10))
        app.buttons["occasion-network"].tap()
        let toggle = app.switches["my-prompts-only-toggle"]
        for _ in 0..<5 {
            if toggle.isHittable { break }
            app.swipeUp()
        }
        if toggle.value as? String == "0" { toggle.tap() }
        if app.buttons["guidance-cancel"].exists {
            app.buttons["guidance-cancel"].tap()
            toggle.tap()
        } else {
            app.buttons["prepare-back"].tap()
            for _ in 0..<6 {
                if app.buttons["occasion-travel"].isHittable { break }
                app.swipeUp()
            }
            app.buttons["occasion-travel"].tap()
            app.buttons["start-session"].tap()
        }
        let cancel = app.buttons["guidance-cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["guidance-write-prompt"].exists)
        capture("Personal-Prompt-Bottom-Guidance")
        cancel.tap()
        XCTAssertFalse(app.buttons["guidance-write-prompt"].exists)
    }

    @MainActor
    func testMyPromptsOnlyPreference() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["occasion-network"].waitForExistence(timeout: 10))
        app.buttons["occasion-network"].tap()
        app.buttons["open-prompt-library"].tap()
        app.buttons["write-own-prompt"].tap()
        let editor = app.textViews["prompt-editor-text"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.tap()
        editor.typeText("What is your favorite personal idea? " + UUID().uuidString.prefix(6))
        app.buttons["save-library-prompt"].tap()
        app.buttons["library-back"].tap()
        let toggle = app.switches["my-prompts-only-toggle"]
        for _ in 0..<5 {
            if toggle.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(toggle.exists)
        if toggle.value as? String == "1" { toggle.tap() }
        toggle.tap()
        XCTAssertEqual(toggle.value as? String, "1")
        app.buttons["prepare-back"].tap()
        app.tabBars.buttons["Profile"].tap()
        for _ in 0..<5 {
            if toggle.isHittable { break }
            app.swipeUp()
        }
        XCTAssertEqual(toggle.value as? String, "1")
        toggle.tap()
        XCTAssertEqual(toggle.value as? String, "0")
    }

    @MainActor
    func testPromptLibraryJourney() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["occasion-network"].waitForExistence(timeout: 10))
        app.buttons["occasion-network"].tap()
        let entry = app.buttons["open-prompt-library"]
        XCTAssertTrue(entry.waitForExistence(timeout: 5))
        XCTAssertTrue(entry.label.contains("Prompt Library"))
        capture("Library-Prepare-Entry")
        entry.tap()
        XCTAssertTrue(app.buttons["write-own-prompt"].waitForExistence(timeout: 5))
        let filter = app.buttons["library-stage-filter"]
        XCTAssertEqual(filter.value as? String, "All")
        capture("Library-Refined-List")
        filter.tap()
        capture("Library-Stage-Filter")
        app.buttons["Explore"].firstMatch.tap()
        XCTAssertEqual(filter.value as? String, "Explore")
        XCTAssertFalse(app.staticTexts["What brought you to this event?"].exists)
        app.buttons["write-own-prompt"].tap()
        let editor = app.textViews["prompt-editor-text"]
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        let stage = app.buttons["prompt-editor-stage"]
        XCTAssertTrue(stage.exists)
        XCTAssertFalse(app.buttons["prompt-stage-tag"].exists)
        XCTAssertFalse(app.staticTexts["Add stage tag"].exists)
        XCTAssertFalse(app.buttons["save-library-prompt"].isEnabled)
        let original = "What would you create on a free weekend? " + UUID().uuidString.prefix(6)
        editor.tap()
        editor.typeText(original)
        app.buttons["finish-prompt-writing"].tap()
        stage.tap()
        app.buttons["Wrap up"].firstMatch.tap()
        stage.tap()
        app.buttons["Explore"].firstMatch.tap()
        capture("Library-Native-Stage")
        app.buttons["save-library-prompt"].tap()
        let row = app.cells.containing(.staticText, identifier: original).firstMatch
        for _ in 0..<4 {
            if row.exists && row.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(row.staticTexts["Written by you"].exists)
        let restingTextX = row.staticTexts[original].frame.minX
        row.swipeRight()
        XCTAssertFalse(app.buttons["Edit"].firstMatch.exists, "A right swipe must not reveal actions")
        row.swipeLeft()
        XCTAssertTrue(app.buttons["Edit"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertLessThan(row.staticTexts[original].frame.minX, restingTextX - 60,
                             "The prompt card must move left to reveal its actions on the right")
        capture("Library-Left-Swipe")
        app.buttons["Edit"].firstMatch.tap()
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        XCTAssertEqual(editor.value as? String, original)
        stage.tap()
        app.buttons["Open"].firstMatch.tap()
        app.buttons["save-library-prompt"].tap()
        app.terminate()
        app.launch()
        app.buttons["occasion-network"].tap()
        app.buttons["open-prompt-library"].tap()
        filter.tap()
        app.buttons["Open"].firstMatch.tap()
        for _ in 0..<4 {
            if row.exists && row.isHittable { break }
            app.swipeUp()
        }
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.swipeLeft()
        app.buttons["Delete"].firstMatch.tap()
        XCTAssertFalse(app.staticTexts[original].exists)
        for _ in 0..<3 { app.swipeDown() }
        filter.tap()
        app.buttons["All"].firstMatch.tap()
        XCTAssertEqual(filter.value as? String, "All")
        app.buttons["generate-prompts"].tap()
        XCTAssertTrue(app.textFields["prompt-generation-direction"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Apple Intelligence")).firstMatch.exists)
        XCTAssertTrue(app.buttons["confirm-generate-prompts"].isEnabled, "An optional direction must not gate generation")
        app.buttons["generation-stage"].tap()
        app.buttons["Explore"].firstMatch.tap()
        capture("Library-Clean-Generate")
        app.buttons["Cancel"].firstMatch.tap()
        XCTAssertTrue(app.buttons["write-own-prompt"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testConversationJourney() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["occasion-network"].waitForExistence(timeout: 10))
        capture("01-Home")
        app.buttons["occasion-network"].tap()
        XCTAssertTrue(app.buttons["start-session"].waitForExistence(timeout: 5))
        capture("02-Prepare")
        app.buttons["start-session"].tap()
        if app.alerts["Session update"].waitForExistence(timeout: 2) {
            app.alerts.buttons["OK"].tap()
        }
        XCTAssertTrue(app.buttons["next-prompt"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["What brought you to this event?"].exists)
        capture("03-Session")

        app.buttons["next-prompt"].tap()
        XCTAssertTrue(app.staticTexts["Which part of the event were you most interested in coming for?"].waitForExistence(timeout: 5))
        app.segmentedControls.buttons["Explore"].tap()
        XCTAssertTrue(app.staticTexts["What part of your work has you most curious right now?"].waitForExistence(timeout: 5))

        app.tabBars.buttons["Profile"].tap()
        XCTAssertTrue(app.switches["hint-mode-toggle"].waitForExistence(timeout: 5))
        capture("04-Profile")

        app.terminate()
        app.launch()
        app.tabBars.buttons["Session"].tap()
        XCTAssertTrue(app.buttons["next-prompt"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["What part of your work has you most curious right now?"].exists)
        app.swipeUp()
        app.buttons["end-session"].tap()
        XCTAssertTrue(app.buttons["keep-session"].waitForExistence(timeout: 5))
        capture("08-EndSession")
        app.buttons["keep-session"].tap()
        XCTAssertTrue(app.buttons["next-prompt"].exists)
        app.buttons["end-session"].tap()
        let endConfirmation = app.buttons["confirm-end-session"].firstMatch
        XCTAssertTrue(endConfirmation.waitForExistence(timeout: 5))
        endConfirmation.tap()
        let findOccasion = app.buttons["Find your occasion"]
        XCTAssertTrue(findOccasion.waitForExistence(timeout: 10))
        capture("Session-Empty")
        findOccasion.tap()
        let search = app.textFields["occasion-search"]
        search.tap()
        search.typeText("wedding")
        XCTAssertTrue(app.buttons["occasion-wedding"].exists)
        XCTAssertFalse(app.buttons["occasion-network"].exists)
        app.buttons["occasion-wedding"].tap()
        XCTAssertTrue(app.staticTexts["How do you know the couple?"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["custom-occasion"].tap()
        let custom = app.textFields["custom-name"]
        XCTAssertTrue(custom.waitForExistence(timeout: 5))
        custom.tap()
        // The search value is prefilled. Use a unique title to verify this exact scene survives relaunch.
        let suffix = " book club " + UUID().uuidString.prefix(6)
        let title = "wedding" + suffix
        custom.typeText(suffix)
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["start-session"].exists)

        app.terminate()
        app.launch()
        let savedScene = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label BEGINSWITH %@", "occasion-custom-", title)
        ).firstMatch
        XCTAssertTrue(savedScene.waitForExistence(timeout: 10))
        savedScene.tap()
        XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 5))
    }

    @MainActor
    func testCustomTimingPreferences() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["Profile"].tap()

        func setMinutes(_ value: String, on row: XCUIElement) {
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            if !row.isHittable { app.swipeUp() }
            row.tap()
            let wheel = app.pickerWheels.firstMatch
            XCTAssertTrue(wheel.waitForExistence(timeout: 5))
            XCTAssertEqual(app.pickerWheels.count, 1)
            wheel.adjust(toPickerWheelValue: value + " min")
            app.buttons["save-session-time"].tap()
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            XCTAssertEqual(row.value as? String, value + " min")
        }

        let duration = app.buttons["profile-duration"]
        let interval = app.buttons["profile-prompt-interval"]
        setMinutes("47", on: duration)
        setMinutes("4", on: interval)

        app.terminate()
        app.launch()
        app.tabBars.buttons["Home"].tap()
        let occasion = app.buttons["occasion-network"]
        XCTAssertTrue(occasion.waitForExistence(timeout: 5))
        occasion.tap()
        app.swipeUp()
        let sessionDuration = app.buttons["session-duration"]
        let sessionInterval = app.buttons["session-prompt-interval"]
        XCTAssertTrue(sessionDuration.waitForExistence(timeout: 5))
        XCTAssertEqual(sessionDuration.value as? String, "47 min")
        XCTAssertEqual(sessionInterval.value as? String, "4 min")
        setMinutes("7", on: sessionInterval)

        app.navigationBars.buttons.firstMatch.tap()
        app.tabBars.buttons["Profile"].tap()
        XCTAssertTrue(interval.waitForExistence(timeout: 5))
        XCTAssertEqual(interval.value as? String, "4 min")
    }

    @MainActor
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testHintMode() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        app.tabBars.buttons["Profile"].tap()
        let hintToggle = app.switches["hint-mode-toggle"]
        XCTAssertTrue(hintToggle.waitForExistence(timeout: 5))
        if hintToggle.value as? String != "1" { hintToggle.tap() }
        XCTAssertEqual(hintToggle.value as? String, "1")
        XCTAssertFalse(app.otherElements["hint-mode-preview"].exists)
        XCTAssertFalse(app.staticTexts["Ask what brought them here."].exists)
        XCTAssertFalse(app.staticTexts["On this device. No account needed."].exists)
        XCTAssertFalse(app.staticTexts["In your own words."].exists)
        capture("09-HintProfile")
        app.tabBars.buttons["Home"].tap()
        app.buttons["occasion-date"].tap()
        XCTAssertTrue(app.staticTexts["Trade a recent favorite place."].waitForExistence(timeout: 5))
        capture("10-HintPrepare")
        app.buttons["start-session"].tap()
        XCTAssertTrue(app.buttons["next-prompt"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Have you been somewhere lately that you really liked?"].exists)
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Unlock to interact")).firstMatch.exists)
        XCUIDevice.shared.press(.home)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.01))
            .press(forDuration: 0.1, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.86)))
        for title in ["Allow", "Always Allow"] {
            if springboard.buttons[title].exists { springboard.buttons[title].firstMatch.tap() }
        }
        XCTAssertTrue(springboard.staticTexts["Trade a recent favorite place."].waitForExistence(timeout: 10))
        XCTAssertFalse(springboard.staticTexts["Have you been somewhere lately that you really liked?"].exists)
        capture("11-HintActivity")
        springboard.buttons["activity-next-prompt"].firstMatch.tap()
        app.activate()
        XCTAssertTrue(app.staticTexts["What made you choose this spot?"].waitForExistence(timeout: 10))
        app.swipeUp()
        app.buttons["end-session"].tap()
        app.buttons["confirm-end-session"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Find your occasion"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Profile"].tap()
        if hintToggle.value as? String == "1" { hintToggle.tap() }
    }

    @MainActor
    func testLiveActivityPresentation() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        let scene = app.buttons["occasion-date"]
        XCTAssertTrue(scene.waitForExistence(timeout: 10))
        app.tabBars.buttons["Session"].tap()
        if app.buttons["end-session"].exists {
            app.buttons["end-session"].tap()
            app.buttons["confirm-end-session"].firstMatch.tap()
            XCTAssertTrue(app.buttons["Find your occasion"].waitForExistence(timeout: 10))
        }
        app.tabBars.buttons["Home"].tap()
        scene.tap()
        app.buttons["start-session"].tap()
        XCTAssertTrue(app.buttons["next-prompt"].waitForExistence(timeout: 10))
        capture("06-ActivitySession")
        XCUIDevice.shared.press(.home)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let top = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.01))
        let bottom = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.86))
        top.press(forDuration: 0.1, thenDragTo: bottom)
        XCTAssertTrue(springboard.staticTexts["culet"].waitForExistence(timeout: 10))
        for title in ["Allow", "Always Allow"] {
            if springboard.buttons[title].exists { springboard.buttons[title].firstMatch.tap() }
        }
        let next = springboard.buttons["activity-next-prompt"].firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        let bookmark = springboard.buttons["activity-save-prompt"].firstMatch
        XCTAssertTrue(bookmark.exists)
        XCTAssertFalse(springboard.buttons["activity-end-session"].exists)
        XCTAssertFalse(springboard.staticTexts["OPEN"].exists)
        capture("05-LiveActivity")

        let wasSaved = bookmark.label == "Remove saved prompt"
        let expectedLabel = wasSaved ? "Save prompt" : "Remove saved prompt"
        bookmark.tap()
        let updatedBookmark = springboard.buttons.matching(
            NSPredicate(format: "identifier == %@ AND label == %@", "activity-save-prompt", expectedLabel)
        ).firstMatch
        XCTAssertTrue(updatedBookmark.waitForExistence(timeout: 15))
        app.activate()
        let appBookmark = app.buttons["save-prompt"]
        XCTAssertTrue(appBookmark.waitForExistence(timeout: 10))
        XCTAssertEqual(appBookmark.label, expectedLabel)
        appBookmark.tap()

        XCUIDevice.shared.press(.home)
        top.press(forDuration: 0.1, thenDragTo: bottom)
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        next.tap()
        app.activate()
        XCTAssertTrue(app.staticTexts["What made you choose this spot?"].waitForExistence(timeout: 10))
        app.swipeUp()
        app.buttons["end-session"].tap()
        app.buttons["confirm-end-session"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Find your occasion"].waitForExistence(timeout: 10))
    }
}
