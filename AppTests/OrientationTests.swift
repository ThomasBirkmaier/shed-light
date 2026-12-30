import Foundation
import Testing

/// Checks which positions of the iPhone the built app names to the system.
@Suite("Positions of the iPhone")
struct OrientationTests {
    @Test("[SR-a1182c/AK-vyqz] [SR-a1182c/AK-zh3d] names portrait and both landscape positions, and no other")
    func namesPositions() throws {
        // The tests run inside the built app, so this is its property list.
        let names: [String] = try #require(
            Bundle.main.object(forInfoDictionaryKey: "UISupportedInterfaceOrientations") as? [String]
        )

        #expect(
            Set(names) == [
                "UIInterfaceOrientationPortrait",
                "UIInterfaceOrientationLandscapeLeft",
                "UIInterfaceOrientationLandscapeRight"
            ]
        )
    }
}
