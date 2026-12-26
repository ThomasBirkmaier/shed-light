import Foundation
import Testing

@testable import ShedLoop

/// Checks the folder of the app in iCloud Drive.
@Suite("Folder in iCloud Drive")
struct CloudFolderTests {
    /// Stands for the container of the app.
    private let container: WorkFolder
    /// The folder that the test opens.
    private let folder: CloudFolder

    /// Prepares an empty container.
    init() throws {
        container = try WorkFolder()
        folder = CloudFolder { [url = container.url] in url }
    }

    /// Returns the names of the files that iCloud Drive would show.
    private func names() throws -> [String] {
        try FileManager.default.contentsOfDirectory(
            at: container.url.appending(path: "Documents"),
            includingPropertiesForKeys: nil
        )
        .map(\.lastPathComponent)
    }

    @Test("[SR-49bda4/AK-c5sq] says in the folder how to add songs")
    func writesGuide() async throws {
        let place: URL = try #require(try await folder.open())

        let file: URL = place.appending(path: FolderGuide.fileName)
        let guide: String = try .init(contentsOf: file, encoding: .utf8)
        #expect(guide == FolderGuide.text)
        #expect(try names() == [FolderGuide.fileName])
    }

    @Test("[SR-49bda4/AK-wvts] leaves a folder with files as it is")
    func keepsFiles() async throws {
        try container.write([1], to: "Documents/Song.mid")
        try await folder.open()

        #expect(try names() == ["Song.mid"])
    }

    @Test("[SR-49bda4/AK-xg7x] goes on without iCloud Drive")
    func worksWithoutCloud() async throws {
        let model: AppModel = .init(store: FileStore(folder: container.url))
        await model.show(CloudFolder { nil })

        #expect(model.problem == nil)
        #expect(try await CloudFolder { nil }.open() == nil)
    }

    @Test("[SR-49bda4] tells the system to show the folder and to let the drummer create others in it")
    func describesFolder() throws {
        let containers: [String: [String: Any]] = try #require(
            Bundle.main.object(forInfoDictionaryKey: "NSUbiquitousContainers") as? [String: [String: Any]]
        )
        let settings: [String: Any] = try #require(containers[CloudFolder.container])

        #expect(settings["NSUbiquitousContainerIsDocumentScopePublic"] as? Bool == true)
        #expect(settings["NSUbiquitousContainerName"] as? String == "ShedLoop")
        #expect(settings["NSUbiquitousContainerSupportedFolderLevels"] as? String == "Any")
    }
}
