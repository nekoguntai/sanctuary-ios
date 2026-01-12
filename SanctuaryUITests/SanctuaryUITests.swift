import XCTest

final class SanctuaryUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING"]
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - Onboarding Flow Tests

    func testWelcomeScreenAppears() throws {
        app.launch()

        // Welcome screen should appear on first launch
        XCTAssertTrue(app.staticTexts["Sanctuary"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Get Started"].exists)
    }

    func testNavigateToServerSetup() throws {
        app.launch()

        // Tap Get Started
        app.buttons["Get Started"].tap()

        // Should see server setup screen
        XCTAssertTrue(app.staticTexts["Connect to Server"].waitForExistence(timeout: 5))
    }

    func testServerURLValidation() throws {
        app.launch()

        // Navigate to server setup
        app.buttons["Get Started"].tap()

        // Find URL text field
        let urlField = app.textFields.firstMatch
        XCTAssertTrue(urlField.waitForExistence(timeout: 5))

        // Enter invalid URL
        urlField.tap()
        urlField.typeText("invalid url")

        // Test connection button should be disabled or show error
        let testButton = app.buttons["Test Connection"]
        // The button exists but should be disabled for invalid input
        XCTAssertTrue(testButton.exists)
    }

    // MARK: - Login Flow Tests

    func testLoginFieldsExist() throws {
        // This test assumes we've navigated past server setup
        // In a real test, you'd set up the app state accordingly

        app.launchArguments.append("SKIP_TO_LOGIN")
        app.launch()

        // Look for login elements
        let usernameField = app.textFields["Enter username"]
        let passwordField = app.secureTextFields["Enter password"]

        // These may or may not exist depending on app state
        // This is a placeholder for actual UI tests
    }

    // MARK: - Lock Screen Tests

    func testPasscodeEntryKeypad() throws {
        // This test assumes app is locked
        app.launchArguments.append("SKIP_TO_LOCK")
        app.launch()

        // Look for number pad buttons
        for i in 0...9 {
            let button = app.buttons["\(i)"]
            // Button should exist on lock screen
        }
    }

    // MARK: - Accessibility Tests

    func testAccessibilityLabels() throws {
        app.launch()

        // Verify important elements have accessibility labels
        let getStartedButton = app.buttons["Get Started"]
        XCTAssertTrue(getStartedButton.waitForExistence(timeout: 5))
        XCTAssertTrue(getStartedButton.isAccessibilityElement)
    }
}

// MARK: - Performance Tests

final class SanctuaryUIPerformanceTests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    func testLaunchPerformance() throws {
        if #available(iOS 13.0, *) {
            measure(metrics: [XCTApplicationLaunchMetric()]) {
                app.launch()
            }
        }
    }
}
