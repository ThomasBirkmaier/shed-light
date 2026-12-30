import XCUIAutomation

/// Checks what a person sees and does in the library and in the small print of its settings.
///
/// The comment of each test names the acceptance criterion in `spec/` that it checks.
final class LibraryPageTests: CheckedTestCase {
    /// The longest time in seconds that the app may take to show something.
    private let patience: TimeInterval = 30
    /// The libraries of others that the app contains.
    private let components: [String] = ["Signalsmith Stretch", "Signalsmith Linear"]
    /// What stands behind the name of such a library.
    private let versionPattern: String = #" \d+(\.\d+)+"#
    /// How the settings tell the pictures per second, how many of them came late, and the delay of the sound.
    private let qualityPattern: String =
        #"Notes: \d+ frames per second, \d+ of \d+ late\. Sound delay: \d+ ms\."#

    /// `[SR-cae53c/AK-xnfw]` The drummer stops the song and starts it again without leaving the library.
    @MainActor
    func testStopsAndStartsInTheLibrary() {
        let app = openLibrary()
        let play = app.buttons["Play"]
        let pause = app.buttons["Pause"]
        check(play.waitForExistence(timeout: patience), "The library does not offer to start the song.")
        play.tap()
        check(pause.waitForExistence(timeout: patience), "The song does not play.")

        pause.tap()
        check(play.waitForExistence(timeout: patience), "The song does not stop.")
        play.tap()
        check(pause.waitForExistence(timeout: patience), "The song does not play on.")

        check(app.buttons["practice"].isHittable, "The library is gone.")
    }

    /// `[SR-55bd8a/AK-t9sx]` The settings lead to the name, the version and the license of each library in the app.
    @MainActor
    func testShowsTheLicenses() {
        let app = openLibrary()
        openSettings(of: app)

        app.descendants(matching: .any)["Licenses"].firstMatch.tap()

        for component in components {
            let title = text(matching: component + versionPattern, of: app)
            check(title.waitForExistence(timeout: patience), "“\(component)” or its version is missing.")
        }
        let licenses = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "MIT License"))
        check(licenses.count == components.count, "The app does not show the license of each library.")
    }

    /// `[SR-bce1e8/AK-x96d]` The settings tell on request how smoothly the notes ran and how late the sound is.
    @MainActor
    func testTellsHowTheNotesRan() {
        let app = openLibrary()
        openSettings(of: app)
        let quality = text(matching: qualityPattern, of: app)
        check(!quality.exists, "The settings tell how the notes ran before anybody asks.")

        let build = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "ShedLight, version"))
        build.firstMatch.tap()

        check(quality.waitForExistence(timeout: patience), "The settings do not tell how the notes ran.")
    }

    /// Returns the first text on the screen that follows a pattern as a whole.
    @MainActor
    private func text(matching pattern: String, of app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", pattern)).firstMatch
    }

    /// Opens the app on an upright iPhone and goes from the notes to the library.
    @MainActor
    private func openLibrary() -> XCUIApplication {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launch()
        let notes = app.descendants(matching: .any)["stage"].firstMatch
        check(notes.waitForExistence(timeout: patience), "The app shows no notes.")
        // A new installation shows the gestures over the notes first.
        let hints = app.buttons["hints"]
        if hints.exists {
            hints.tap()
        }
        let isReady = notes.wait(for: \.isHittable, toEqual: true, timeout: patience)
        check(isReady, "The notes stay covered.")
        app.buttons["library"].tap()
        let settings = app.buttons["Settings"].firstMatch
        let isOpen = settings.wait(for: \.isHittable, toEqual: true, timeout: patience)
        check(isOpen, "The library did not open.")
        return app
    }

    /// Opens the settings from the library, down to their small print.
    @MainActor
    private func openSettings(of app: XCUIApplication) {
        app.buttons["Settings"].firstMatch.tap()
        let licenses = app.descendants(matching: .any)["Licenses"].firstMatch
        check(licenses.waitForExistence(timeout: patience), "The settings show no small print.")
    }
}
