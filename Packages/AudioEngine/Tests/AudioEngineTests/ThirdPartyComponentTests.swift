import AudioEngine
import Foundation
import Testing

struct ThirdPartyComponentTests {
    /// The folder with the sources of the libraries.
    private static let folder: URL = .init(filePath: #filePath)
        .appending(path: "../../../third_party")
        .standardized

    /// Returns the license at a path below that folder.
    private static func license(at path: String) throws -> String {
        try String(contentsOf: folder.appending(path: path), encoding: .utf8)
            .trimmingCharacters(in: .newlines)
    }

    @Test(
        "[SR-55bd8a/AK-d9z8] The app shows each license as it stands in the repository",
        arguments: [
            ("Signalsmith Stretch", "signalsmith-stretch/LICENSE.txt"),
            ("Signalsmith Linear", "signalsmith-stretch/signalsmith-linear/LICENSE.txt")
        ]
    )
    func showsLicense(name: String, path: String) throws {
        let component = try #require(ThirdPartyComponent.all.first { $0.name == name })

        #expect(try component.license == Self.license(at: path))
    }

    @Test("[SR-55bd8a/AK-d9z8] The app leaves out no license of a library in the repository")
    func showsEveryLicense() throws {
        let paths = try FileManager.default
            .subpathsOfDirectory(atPath: Self.folder.path(percentEncoded: false))
            .filter { path in path.hasSuffix("LICENSE.txt") }
        let licenses = try paths.map(Self.license)

        #expect(!licenses.isEmpty)
        #expect(Set(licenses) == Set(ThirdPartyComponent.all.map(\.license)))
    }
}
