import Foundation
import Testing

@testable import ShedLight

/// Checks what the app does while the drummer compares the notes of a song with its recording.
@Suite("App while comparing")
struct AppModelMatchTests {
    /// The files of the test.
    private let folder: WorkFolder

    /// Prepares an app without any data.
    init() throws { folder = try WorkFolder() }

    @Test("[SR-0e0108/AK-n9rv] plays what is mute only while the drummer compares, and keeps the levels")
    func hearsAllWhileComparing() async throws {
        let app: AppModel = .init(store: FileStore(folder: folder.url.appending(path: "Store")))
        await app.start()
        await app.receive([try folder.write(MIDIFile.bytes(bars: 8, keys: []), to: "Song.mid")])
        await app.takeSongs()
        app.settings.sound.band.isMuted = true
        app.settings.sound.click = SoundLevel(value: 0)
        let levels: SoundSettings = app.settings.sound
        let studio: Studio = try #require(app.studio)
        #expect(studio.settings == levels)

        app.checkNotes()
        app.isMatching = true
        #expect(studio.settings.band.heard > 0)
        #expect(studio.settings.click.heard > 0)
        #expect(app.settings.sound == levels)

        app.isMatching = false
        #expect(studio.settings == levels)

        app.isMatching = true
        #expect(studio.settings != levels)
        app.closeLibrary()
        #expect(studio.settings == levels)
        #expect(app.settings.sound == levels)
    }
}
