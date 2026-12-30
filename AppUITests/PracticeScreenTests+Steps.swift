import XCTest

/// The steps that several tests of the practice screen share.
extension PracticeScreenTests {
    /// How long a test waits for the app, in seconds.
    private static let longestWait: TimeInterval = 30

    /// The longest time in seconds that the app may take to show or turn its screen.
    var patience: TimeInterval { Self.longestWait }

    /// The notes on the screen.
    @MainActor
    func stage(of app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)["stage"].firstMatch
    }

    /// Opens the app with the iPhone in a given position and waits for the notes.
    @MainActor
    func openApp(turnedTo orientation: UIDeviceOrientation) -> XCUIApplication {
        XCUIDevice.shared.orientation = orientation
        let app = XCUIApplication()
        app.launch()
        // A new installation shows the gestures over the notes first.
        let hints = app.buttons["hints"]
        if stage(of: app).waitForExistence(timeout: patience), hints.exists {
            keepScreenshot(named: "Gestures")
            hints.tap()
        }
        let isReady = stage(of: app).wait(for: \.isHittable, toEqual: true, timeout: patience)
        check(isReady, "The app shows no notes.")
        return app
    }

    /// Waits until the controls beside the island no longer show where they live.
    ///
    /// The notes and the buttons beside them move with the controls.
    @MainActor
    func waitForClosedControls(of app: XCUIApplication) {
        let controls = app.descendants(matching: .any)["island"].firstMatch
        check(
            !controls.exists || controls.wait(for: \.isClosed, toEqual: true, timeout: patience),
            "The controls stay open."
        )
    }

    /// Waits until elements no longer move and returns their places.
    @MainActor
    func restingPlaces(of elements: [XCUIElement]) -> [CGRect] {
        var places: [CGRect] = []
        var newPlaces = elements.map(\.frame)
        while newPlaces != places {
            places = newPlaces
            newPlaces = elements.map(\.frame)
        }
        return places
    }

    /// Waits until the notes say that the song plays, or that it does not.
    @MainActor
    func waitForSong(of app: XCUIApplication, toPlay isPlaying: Bool) -> Bool {
        stage(of: app).wait(for: \.isPlaying, toEqual: isPlaying, timeout: patience)
    }

    /// Waits until the window is wider than high, or the other way round.
    @MainActor
    func waitForWindow(of app: XCUIApplication, toBeWide isWide: Bool) -> Bool {
        app.windows.firstMatch.wait(for: \.isWide, toEqual: isWide, timeout: patience)
    }

    /// Keeps a picture of the screen with the test result.
    ///
    /// The picture shows the whole screen, because one of the app alone is cut off in landscape.
    @MainActor
    func keepScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
