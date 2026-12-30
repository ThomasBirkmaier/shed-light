import Foundation
import PracticeCore
import Synchronization
import Testing

@testable import ShedLight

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
        folder = CloudFolder(pause: .zero) { [url = container.url] in url }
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
        let store: FileStore = .init(folder: container.url)
        let song: LibrarySong.ID = try await container.importSong(keys: [], into: SongShelf(store: store))
        let model: AppModel = .init(store: store)
        await model.start()
        let missing: CloudFolder = .init(pause: .zero) { nil }
        #expect(try await missing.open() == nil)

        let search: Task<Void, Never> = .init { await model.follow(missing) }
        while model.keeper?.state != .missing {
            await Task.yield()
        }
        search.cancel()
        await search.value
        #expect(model.problem == nil)
        await model.open(song)
        model.practice?.send(.togglePlayback)
        #expect(model.practice?.title == "Song")
        #expect(model.practice?.session.isPlaying == true)
        model.practice?.stop()
    }

    @Test("[SR-49bda4/AK-mszr] finds the folder that the system denies at first")
    func waitsForFolder() async throws {
        let answers: Mutex<[URL?]> = .init([container.url, nil, nil])
        let late: CloudFolder = .init(pause: .zero) { answers.withLock { answers in answers.removeLast() } }
        var absences: Int = 0

        let place: URL = try await late.wait { absences += 1 }

        #expect(place.lastPathComponent == "Documents")
        #expect(absences == 2)
    }

    @Test("[SR-49bda4/AK-f35b] has the system show the folder, with others in it")
    func describesFolder() throws {
        let containers: [String: [String: Any]] = try #require(
            Bundle.main.object(forInfoDictionaryKey: "NSUbiquitousContainers") as? [String: [String: Any]]
        )
        let settings: [String: Any] = try #require(containers[CloudFolder.container])

        #expect(settings["NSUbiquitousContainerIsDocumentScopePublic"] as? Bool == true)
        #expect(settings["NSUbiquitousContainerName"] as? String == "ShedLight")
        #expect(settings["NSUbiquitousContainerSupportedFolderLevels"] as? String == "Any")
    }
}
