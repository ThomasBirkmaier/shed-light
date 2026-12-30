import Foundation
import Testing

@testable import ShedLight

/// Checks what the installed app tells the iPhone about itself.
///
/// The tests run inside the app, so its bundle is the main one.
@Suite("Installed app")
struct InstalledAppTests {
    @Test("[SR-3176ff/AK-drkv] runs from iOS 26 on")
    func namesOldestSystem() {
        let system: String? = Bundle.main.object(forInfoDictionaryKey: "MinimumOSVersion") as? String

        #expect(system == "26.0")
    }

    @Test("[SR-3176ff/AK-jt59] is made for the iPhone and for no other device")
    func namesDevices() {
        // The system counts the iPhone as 1 and the iPad as 2.
        let devices: Any? = Bundle.main.object(forInfoDictionaryKey: "UIDeviceFamily")

        #expect(devices as? [Int] == [1])
    }

    @Test("[SR-11ca00/AK-v9v7] leaves the look to the iPhone until the drummer chooses one")
    func leavesTheLookToTheIPhone() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "UIUserInterfaceStyle") == nil)
        #expect(AppSettings.standard.brightness == .automatic)
    }
}
