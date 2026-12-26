import AudioEngine
import Foundation
import Testing

struct ThirdPartyComponentTests {
    @Test(
        "The app shows each license as it stands in the repository",
        arguments: [
            ("Signalsmith Stretch", "signalsmith-stretch/LICENSE.txt"),
            ("Signalsmith Linear", "signalsmith-stretch/signalsmith-linear/LICENSE.txt")
        ]
    )
    func showsLicense(name: String, path: String) throws {
        let folder = URL(filePath: #filePath).appending(path: "../../../third_party").standardized
        let text = try String(contentsOf: folder.appending(path: path), encoding: .utf8)

        let component = try #require(ThirdPartyComponent.all.first { $0.name == name })

        #expect(component.license == text.trimmingCharacters(in: .newlines))
    }
}
