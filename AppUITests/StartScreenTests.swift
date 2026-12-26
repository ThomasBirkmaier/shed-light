import XCTest

/// Checks what a person sees on the start screen.
///
/// The comment of each test names the acceptance criterion in `spec/` that it checks.
final class StartScreenTests: CheckedTestCase {
    /// The longest time in seconds that the app may take to show or turn its screen.
    private let patience: TimeInterval = 30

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
            return "Version \(version), build \(number)"
        }
    }

    /// `[SR-344672/AK-fsr6]` The start screen names the version and the build number.
    @MainActor
    func testNamesTheInstalledBuild() throws {
        let app = openApp(turnedTo: .portrait)

        let buildLine = try app.staticTexts[expectedBuildLine]
        check(buildLine.waitForExistence(timeout: patience), "The start screen does not name the build.")
        keepScreenshot(named: "Portrait")
    }

    /// `[SR-7377d8/AK-w9zp]` The screen turns from landscape to portrait.
    @MainActor
    func testTurnsToPortrait() throws {
        let app = openApp(turnedTo: .landscapeLeft)
        check(waitForWindow(of: app, toBeWide: true), "The app did not open in landscape.")

        XCUIDevice.shared.orientation = .portrait

        check(waitForWindow(of: app, toBeWide: false), "The screen did not turn to portrait.")
        check(try app.staticTexts[expectedBuildLine].isHittable, "The build is not visible in portrait.")
    }

    /// `[SR-7377d8/AK-yx9q]` The screen turns from portrait to landscape left.
    @MainActor
    func testTurnsToLandscapeLeft() throws {
        try checkTurn(to: .landscapeLeft, named: "Landscape left")
    }

    /// `[SR-7377d8/AK-dq2v]` The screen turns from portrait to landscape right.
    @MainActor
    func testTurnsToLandscapeRight() throws {
        try checkTurn(to: .landscapeRight, named: "Landscape right")
    }

    /// Opens the app with the iPhone in a given position.
    @MainActor
    private func openApp(turnedTo orientation: UIDeviceOrientation) -> XCUIApplication {
        XCUIDevice.shared.orientation = orientation
        let app = XCUIApplication()
        app.launch()
        return app
    }

    /// Turns the iPhone from portrait to a landscape position and checks that the screen follows.
    @MainActor
    private func checkTurn(to orientation: UIDeviceOrientation, named name: String) throws {
        let app = openApp(turnedTo: .portrait)
        check(waitForWindow(of: app, toBeWide: false), "The app did not open in portrait.")

        XCUIDevice.shared.orientation = orientation

        check(waitForWindow(of: app, toBeWide: true), "The screen did not turn: \(name).")
        check(try app.staticTexts[expectedBuildLine].isHittable, "The build is not visible: \(name).")
        keepScreenshot(named: name)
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
}
