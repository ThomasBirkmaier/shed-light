import XCTest

/// Checks what a person sees and does on the practice screen.
///
/// The comment of each test names the acceptance criterion in `spec/` that it checks.
final class PracticeScreenTests: CheckedTestCase {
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
        app.buttons["practice"].tap()
        check(stage(of: app).wait(for: \.isHittable, toEqual: true, timeout: patience), "The notes are gone.")
        let controls = app.descendants(matching: .any)["island"].firstMatch
        check(controls.isClosed, "The touch beside the island opened the controls.")
    }

    /// `[SR-35d4e7/AK-nzzg]` A finger on the notes or on the small picture hides the controls, also in a pause.
    @MainActor
    func testHidesControlsAfterATouch() {
        let app = openApp(turnedTo: .landscapeLeft)
        check(waitForWindow(of: app, toBeWide: true), "The app did not open in landscape.")
        waitForClosedControls(of: app)
        let controls = app.descendants(matching: .any)["island"].firstMatch

        for picture in [stage(of: app), app.descendants(matching: .any)["songLine"].firstMatch] {
            controls.coordinate(withNormalizedOffset: CGVector(dx: middle, dy: upperPart)).tap()
            check(controls.wait(for: \.isClosed, toEqual: false, timeout: patience), "They stay closed.")
            picture.swipeLeft()
            waitForClosedControls(of: app)
        }
        check(!stage(of: app).isPlaying, "The finger started the song.")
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
        // The controls live at the camera, which lies at the left if the iPhone was turned to the left.
        let controls = app.descendants(matching: .any)["island"].firstMatch
        let isLeft = orientation == .landscapeLeft
        check(
            controls.wait(for: \.isAtLeftEdge, toEqual: isLeft, timeout: patience),
            "The screen stands upside down: \(name)."
        )
        keepScreenshot(named: name)
    }
}

extension XCUIElement {
    /// Whether the element is wider than high.
    @MainActor var isWide: Bool { frame.width > frame.height }
    /// Whether the element lies at the left edge of the screen and not at the right one.
    @MainActor var isAtLeftEdge: Bool { frame.minX < frame.width }
    /// Whether the element says that it is closed.
    @MainActor var isClosed: Bool { value as? String == "closed" }
    /// Whether the element names what repeats.
    @MainActor var isInLoop: Bool { label.contains("Loop: ") }
    /// Whether the element says that the song plays.
    @MainActor var isPlaying: Bool { (value as? String)?.hasPrefix("Playing") == true }
}
