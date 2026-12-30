import Foundation
import Notation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks that the app names what fails and goes on with the rest.
@Suite("App after a failure")
struct AppModelFailureTests {
    /// Bytes that no file of the app holds.
    private static let noise: [UInt8] = [1]

    /// The files of the test.
    private let folder: WorkFolder
    /// Keeps what the app saves.
    private let store: FileStore

    /// Prepares an app without any data.
    init() throws {
        folder = try WorkFolder()
        store = FileStore(folder: folder.url.appending(path: "Store"))
    }

    /// Makes the app unable to store one of its files, as if the iPhone had no free room.
    private func block(_ name: String) throws {
        try? FileManager.default.removeItem(at: folder.url.appending(path: "Store/\(name)"))
        // A file cannot take the place of a folder with content.
        try folder.write(Self.noise, to: "Store/\(name)/file")
    }

    /// Takes a song into the library of an app.
    private func importSong(_ name: String, into app: AppModel) async throws {
        await app.receive([try folder.write(MIDIFile.bytes(bars: 8, keys: []), to: "\(name).mid")])
        await app.takeSongs()
    }

    @Test("[SR-0f7634/AK-y43q] stops a song without sound, says why, and lets the drummer start it again")
    func stopsSilentSong() async throws {
        let app: AppModel = .init(store: store)
        await app.start()
        let practice: PracticeModel = try #require(app.practice)
        practice.send(.togglePlayback)
        #expect(practice.session.isPlaying)

        app.studio?.report(SoundError.noOutput)

        #expect(!practice.session.isPlaying)
        #expect(app.problem?.title == "The sound stopped")
        #expect(app.problem?.message == ErrorWords.text(for: SoundError.noOutput))
        practice.send(.togglePlayback)
        #expect(practice.session.isPlaying)
        practice.stop()
    }

    @Test("[SR-0f7634/AK-bp2y] uses a setting that it cannot store, and says so")
    func usesLostSetting() async throws {
        let app: AppModel = .init(store: store)
        await app.start()
        #expect(app.problem == nil)
        try block("settings.json")

        app.settings.style = .handPath

        #expect(app.problem?.title == "The settings could not be saved")
        #expect(app.practice?.style == .handPath)
    }

    @Test("[SR-0f7634/AK-whgk] opens a song with the usual settings if it can read none, and says so")
    func startsWithUsualSettings() async throws {
        try folder.write(Self.noise, to: "Store/settings.json")
        let app: AppModel = .init(store: store)

        await app.start()

        #expect(app.problem?.title == "The settings could not be read")
        #expect(app.practice != nil)
        #expect(app.settings.sound == AppSettings.standard.sound)
    }

    @Test("[SR-0f7634/AK-rk2z] keeps its library when it cannot save another song, and says so")
    func keepsLibraryWithoutRoom() async throws {
        let app: AppModel = .init(store: store)
        await app.start()
        try await importSong("First", into: app)
        #expect(app.problem == nil)
        try block("library.json")

        try await importSong("Second", into: app)

        #expect(app.problem?.title == "The song could not be saved")
        #expect(app.shelf?.library.songs.map(\.title) == ["First"])
    }
}
