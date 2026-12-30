import CoreGraphics
import UIKit
import XCTest

/// Checks that the screen of the app is light or dark like the iPhone.
///
/// The comment of each test names the acceptance criterion in `spec/` that it checks.
final class LookTests: CheckedTestCase {
    /// The longest time in seconds that the app may take to show its screen.
    private let patience: TimeInterval = 30
    /// How much brighter the light look is than the dark one at least, on a scale up to 255.
    private let contrast: Int = 64
    /// The distance between two places in a picture whose brightness counts, in bytes.
    private let step: Int = 400

    /// `[SR-11ca00/AK-v9v7]` Until the drummer chooses a look, the app has that of the iPhone.
    @MainActor
    func testHasTheLookOfTheIPhone() throws {
        let usual = XCUIDevice.shared.appearance
        defer { XCUIDevice.shared.appearance = usual }

        let dark = try brightness(in: .dark)
        let light = try brightness(in: .light)

        check(dark + contrast < light, "The app does not have the look of the iPhone.")
    }

    /// Opens the app on an iPhone with a look and returns the mean brightness of the screen, up to 255.
    ///
    /// - Throws: An error that fails the test if the screen gives no picture.
    @MainActor
    private func brightness(in look: XCUIDevice.Appearance) throws -> Int {
        XCUIDevice.shared.appearance = look
        let app = XCUIApplication()
        app.launch()
        let stage = app.descendants(matching: .any)["stage"].firstMatch
        check(stage.waitForExistence(timeout: patience), "The app shows no notes.")
        // A new installation shows the gestures over the notes first.
        let hints = app.buttons["hints"]
        if hints.exists {
            hints.tap()
        }
        check(stage.wait(for: \.isHittable, toEqual: true, timeout: patience), "The gestures stay.")

        let picture = try XCTUnwrap(XCUIScreen.main.screenshot().image.cgImage)
        let bytes = try XCTUnwrap(picture.dataProvider?.data) as Data
        let shades = stride(from: 0, to: bytes.count, by: step).map { Int(bytes[$0]) }
        return shades.reduce(0, +) / max(shades.count, 1)
    }
}
