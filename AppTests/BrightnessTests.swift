import SwiftUI
import Testing

@testable import ShedLight

/// Checks which look the app asks the system for.
@Suite("Look")
struct BrightnessTests {
    @Test("[SR-11ca00/AK-v9v7] leaves the look to the iPhone until the drummer chooses one")
    func leavesLookToSystem() {
        #expect(AppSettings.standard.brightness == .automatic)
        #expect(Brightness.automatic.colorScheme == nil)
    }

    @Test("has the look that the drummer chose")
    func takesChosenLook() {
        #expect(Brightness.dark.colorScheme == ColorScheme.dark)
        #expect(Brightness.light.colorScheme == ColorScheme.light)
    }
}
