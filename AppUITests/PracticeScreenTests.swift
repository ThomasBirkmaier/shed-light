import XCTest

/// Checks what a person sees and does on the practice screen.
///
/// The comment of each test names the acceptance criterion in `spec/` that it checks.
final class PracticeScreenTests: CheckedTestCase {
    /// The longest time in seconds that the app may take to show or turn its screen.
    private let patience: TimeInterval = 30
    /// The time in seconds after which a screen that should not turn would have turned.
    private let moment: TimeInterval = 5
    /// A place at the left edge of a button, as a part of its width, and its middle, as a part of its height.
    private let leftEdge: CGFloat = 0.05
    private let middle: CGFloat = 0.5
    /// A place beside the camera island and above it, as a part of the height of the strip that opens the controls.
    private let upperPart: CGFloat = 0.2
    /// The distance of a finger from the left edge of the display in points, and how far it moves from there.
    private let edgeDistance: CGFloat = 4
    private let swipeWay: CGFloat = 260
    /// A place above the settings for the click, as a part of the height of an iPhone on its side.
    private let aboveSettings: CGFloat = 0.12

    /// The line that names the installed build.
    ///
    /// The tests are built with the same version and number as the app.
    private var expectedBuildLine: String {
        get throws {
            let bundle = Bundle(for: Self.self)
            let version = try XCTUnwrap(
                bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
            )
            let number = try XCTUnwrap(bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String)
            return "ShedLight, version \(version), build \(number)"
        }
    }

    /// `[SR-344672/AK-fsr6]` The settings name the version and the build number.
    @MainActor
    func testNamesTheInstalledBuild() throws {
        let app = openApp(turnedTo: .portrait)

        openSettings(of: app)

        let buildLine = try app.buttons[expectedBuildLine]
        check(buildLine.waitForExistence(timeout: patience), "The settings do not name the build.")
        keepScreenshot(named: "Settings")
    }

    /// `[SR-7cadcf/AK-vfxx]` `[SR-c5442e/AK-y6mt]` The settings offer the pages for support and for privacy.
    @MainActor
    func testOffersTheWebPages() {
        let app = openApp(turnedTo: .portrait)

        openSettings(of: app)

        for title in ["Support", "Privacy policy"] {
            // Nobody taps the rows here, because each of them leaves the app.
            let row = app.descendants(matching: .any)[title].firstMatch
            check(row.waitForExistence(timeout: patience), "The settings do not offer the page “\(title)”.")
        }
    }

    /// `[SR-9817b1/AK-wnjn]` A setting shows its explanation only on request.
    @MainActor
    func testExplainsASetting() {
        let app = openApp(turnedTo: .portrait)
        openSettings(of: app)
        let sign = app.buttons["About “Loudness”"]
        check(sign.waitForExistence(timeout: patience), "The setting has no sign for its explanation.")
        let explanation = app.staticTexts["explanation"]
        check(!explanation.exists, "The explanation shows before the drummer asks for it.")

        sign.tap()

        check(explanation.waitForExistence(timeout: patience), "The setting does not explain itself.")
        keepScreenshot(named: "Explanation")
    }

    /// `[SR-3f77c2/AK-sb5c]` `[SR-f00c2c/AK-jwhw]` A new installation shows notes, and a tap on them starts the song.
    @MainActor
    func testPlaysAfterATap() {
        let app = openApp(turnedTo: .portrait)

        stage(of: app).tap()

        check(waitForSong(of: app, toPlay: true), "The song does not play after a tap.")
        keepScreenshot(named: "Playing")
        stage(of: app).tap()
        check(waitForSong(of: app, toPlay: false), "The song does not stop after a tap.")
    }

    /// `[SR-cae53c/AK-m4ys]` The song plays on in its loop while the drummer looks into the library.
    @MainActor
    func testPlaysOnInTheLibrary() {
        let app = openApp(turnedTo: .portrait)
        app.descendants(matching: .any)["songLine"].firstMatch.tap()
        stage(of: app).tap()
        check(waitForSong(of: app, toPlay: true), "The song does not play after a tap.")

        app.buttons["library"].tap()
        let song = app.buttons["practice"]
        check(song.waitForExistence(timeout: patience), "The library does not show the open song.")
        // While the band still loads, the player says so instead.
        let tellsLoop = song.wait(for: \.isInLoop, toEqual: true, timeout: patience)
        check(tellsLoop, "The library does not tell what repeats.")
        let loop = song.label
        check(app.buttons["Pause"].exists, "The library does not offer to stop the song.")
        keepScreenshot(named: "Library")
        song.tap()

        check(stage(of: app).wait(for: \.isHittable, toEqual: true, timeout: patience), "The notes are gone.")
        check(waitForSong(of: app, toPlay: true), "The song does not play on.")
        app.buttons["library"].tap()
        check(song.waitForExistence(timeout: patience), "The library does not show the song again.")
        check(song.label == loop, "Something else repeats.")
    }

    /// `[SR-7377d8/AK-w9zp]` The screen turns from landscape to portrait.
    @MainActor
    func testTurnsToPortrait() {
        let app = openApp(turnedTo: .landscapeLeft)
        check(waitForWindow(of: app, toBeWide: true), "The app did not open in landscape.")

        XCUIDevice.shared.orientation = .portrait

        check(waitForWindow(of: app, toBeWide: false), "The screen did not turn to portrait.")
        check(stage(of: app).isHittable, "The notes are not visible in portrait.")
    }

    /// `[SR-7377d8/AK-yx9q]` The screen turns from portrait to landscape left.
    @MainActor
    func testTurnsToLandscapeLeft() {
        checkTurn(to: .landscapeLeft, named: "Landscape left")
    }

    /// `[SR-7377d8/AK-dq2v]` The screen turns from portrait to landscape right.
    @MainActor
    func testTurnsToLandscapeRight() {
        checkTurn(to: .landscapeRight, named: "Landscape right")
    }

    /// `[SR-7377d8/AK-qhbm]` The screen stays on its side if the drummer wants so.
    @MainActor
    func testStaysOnItsSide() {
        let app = openApp(turnedTo: .landscapeLeft)
        check(waitForWindow(of: app, toBeWide: true), "The app did not open in landscape.")
        openSettings(of: app)
        let rotation = app.descendants(matching: .any)
            .matching(identifier: "Rotation")
            .containing(.button, identifier: "Landscape")
            .firstMatch
        check(rotation.waitForExistence(timeout: patience), "The settings have none for the rotation.")

        rotation.buttons["Landscape"].tap()
        XCUIDevice.shared.orientation = .portrait

        check(
            !app.windows.firstMatch.wait(for: \.isWide, toEqual: false, timeout: moment), "The screen turned."
        )
        keepScreenshot(named: "On its side")
        rotation.buttons["Auto"].tap()
        check(waitForWindow(of: app, toBeWide: false), "The screen does not turn again.")
    }

    /// `[SR-35d4e7/AK-n4vb]` The button beside the island opens the library, also at its edge.
    @MainActor
    func testOpensLibraryBesideIsland() {
        let app = openApp(turnedTo: .landscapeLeft)
        check(waitForWindow(of: app, toBeWide: true), "The app did not open in landscape.")
        waitForClosedControls(of: app)

        let edge = CGVector(dx: leftEdge, dy: middle)
        app.buttons["library"].coordinate(withNormalizedOffset: edge).tap()

        let settings = app.buttons["Settings"].firstMatch
        check(settings.waitForExistence(timeout: patience), "The library did not open.")
    }

    /// `[SR-0b4618/AK-wq7f]` A swipe from the left edge leads from the notes to the library, and none does elsewhere.
    @MainActor
    func testSwipesBackToTheLibrary() {
        let app = openApp(turnedTo: .portrait)
        let settings = app.buttons["Settings"].firstMatch

        stage(of: app).swipeRight()
        check(!settings.isHittable, "A swipe over the notes leads to the library.")
        swipeRight(from: middle, of: app)

        check(settings.wait(for: \.isHittable, toEqual: true, timeout: patience), "The library did not open.")
        app.buttons["practice"].tap()
        check(stage(of: app).wait(for: \.isHittable, toEqual: true, timeout: patience), "The notes are gone.")
    }

    /// `[SR-0b4618/AK-vq5z]` Beside the island, a swipe opens the controls, and above it the library.
    @MainActor
    func testSwipesBesideAndAboveIsland() {
        let app = openApp(turnedTo: .landscapeLeft)
        check(waitForWindow(of: app, toBeWide: true), "The app did not open in landscape.")
        waitForClosedControls(of: app)
        let controls = app.descendants(matching: .any)["island"].firstMatch
        let settings = app.buttons["Settings"].firstMatch

        swipeRight(from: middle, of: app)
        check(controls.wait(for: \.isClosed, toEqual: false, timeout: patience), "The controls stay closed.")
        check(!settings.isHittable, "A swipe beside the island leads to the library.")
        // A tap on the camera island itself does not reach the app, so this one lies above it.
        controls.coordinate(withNormalizedOffset: CGVector(dx: middle, dy: upperPart)).tap()
        waitForClosedControls(of: app)
        swipeRight(from: upperPart, of: app)

        check(settings.wait(for: \.isHittable, toEqual: true, timeout: patience), "The library did not open.")
        app.buttons["practice"].tap()
        check(stage(of: app).wait(for: \.isHittable, toEqual: true, timeout: patience), "The notes are gone.")
        check(controls.isClosed, "The swipe above the island opened the controls.")
    }

    /// `[SR-902ca5/AK-rr7r]` `[SR-902ca5/AK-k2tw]` The click settings move nothing and close again.
    @MainActor
    func testKeepsNotesUnderClickSettings() {
        let app = openApp(turnedTo: .landscapeRight)
        check(waitForWindow(of: app, toBeWide: true), "The app did not open in landscape.")
        waitForClosedControls(of: app)
        let beside = CGVector(dx: middle, dy: upperPart)
        app.descendants(matching: .any)["island"].firstMatch.coordinate(withNormalizedOffset: beside).tap()
        let click = app.buttons["click"]
        check(click.wait(for: \.isHittable, toEqual: true, timeout: patience), "The controls do not open.")
        let places = restingPlaces(of: [stage(of: app), click])

        click.tap()

        let choice = app.buttons["MIDI file"]
        check(choice.waitForExistence(timeout: patience), "The settings for the click do not open.")
        keepScreenshot(named: "Click")
        check(restingPlaces(of: [stage(of: app), click]) == places, "The notes or the controls moved.")

        click.tap()
        check(choice.waitForNonExistence(timeout: patience), "The button does not close the settings.")
        click.tap()
        check(choice.waitForExistence(timeout: patience), "The settings for the click do not open again.")
        app.coordinate(withNormalizedOffset: CGVector(dx: middle, dy: aboveSettings)).tap()
        check(choice.waitForNonExistence(timeout: patience), "A tap beside the settings changes nothing.")
        check(!stage(of: app).isPlaying, "The tap beside the settings started the song.")
    }

    /// The notes on the screen.
    @MainActor
    private func stage(of app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)["stage"].firstMatch
    }

    /// Swipes from the left edge of the screen to the right.
    ///
    /// - Parameters:
    ///   - height: The place of the finger as a part of the height of the screen.
    ///   - app: The app.
    @MainActor
    private func swipeRight(from height: CGFloat, of app: XCUIApplication) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: height))
            .withOffset(CGVector(dx: edgeDistance, dy: 0))
        start.press(forDuration: 0, thenDragTo: start.withOffset(CGVector(dx: swipeWay, dy: 0)))
    }

    /// Opens the app with the iPhone in a given position and waits for the notes.
    @MainActor
    private func openApp(turnedTo orientation: UIDeviceOrientation) -> XCUIApplication {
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
    private func waitForClosedControls(of app: XCUIApplication) {
        let controls = app.descendants(matching: .any)["island"].firstMatch
        check(
            !controls.exists || controls.wait(for: \.isClosed, toEqual: true, timeout: patience),
            "The controls stay open."
        )
    }

    /// Waits until elements no longer move and returns their places.
    @MainActor
    private func restingPlaces(of elements: [XCUIElement]) -> [CGRect] {
        var places: [CGRect] = []
        var newPlaces = elements.map(\.frame)
        while newPlaces != places {
            places = newPlaces
            newPlaces = elements.map(\.frame)
        }
        return places
    }

    /// Opens the settings by way of the library.
    @MainActor
    private func openSettings(of app: XCUIApplication) {
        waitForClosedControls(of: app)
        app.buttons["library"].tap()
        let settings = app.buttons["Settings"].firstMatch
        check(settings.waitForExistence(timeout: patience), "The library does not lead to the settings.")
        settings.tap()
    }

    /// Turns the iPhone from portrait to a landscape position and checks that the screen follows.
    @MainActor
    private func checkTurn(to orientation: UIDeviceOrientation, named name: String) {
        let app = openApp(turnedTo: .portrait)
        check(waitForWindow(of: app, toBeWide: false), "The app did not open in portrait.")

        XCUIDevice.shared.orientation = orientation

        check(waitForWindow(of: app, toBeWide: true), "The screen did not turn: \(name).")
        check(stage(of: app).isHittable, "The notes are not visible: \(name).")
        keepScreenshot(named: name)
    }

    /// Waits until the notes say that the song plays, or that it does not.
    @MainActor
    private func waitForSong(of app: XCUIApplication, toPlay isPlaying: Bool) -> Bool {
        stage(of: app).wait(for: \.isPlaying, toEqual: isPlaying, timeout: patience)
    }

    /// Waits until the window is wider than high, or the other way round.
    @MainActor
    private func waitForWindow(of app: XCUIApplication, toBeWide isWide: Bool) -> Bool {
        app.windows.firstMatch.wait(for: \.isWide, toEqual: isWide, timeout: patience)
    }

    /// Keeps a picture of the screen with the test result.
    ///
    /// The picture shows the whole screen, because one of the app alone is cut off in landscape.
    @MainActor
    private func keepScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

extension XCUIElement {
    /// Whether the element is wider than high.
    @MainActor var isWide: Bool { frame.width > frame.height }
    /// Whether the element says that it is closed.
    @MainActor var isClosed: Bool { value as? String == "closed" }
    /// Whether the element names what repeats.
    @MainActor var isInLoop: Bool { label.contains("Loop: ") }
    /// Whether the element says that the song plays.
    @MainActor var isPlaying: Bool { (value as? String)?.hasPrefix("Playing") == true }
}
