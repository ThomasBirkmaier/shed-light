import CoreGraphics
import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks how the drummer comes back from the notes to the library and goes over to it for a moment.
@Suite("Notes as the last page")
struct WayBackTests {
    /// The size of the display of an iPhone on its side in points, and a place at its left edge.
    private static let size: CGSize = .init(width: 956, height: 440)
    private static let edge: CGPoint = .init(x: 4, y: 40)

    /// The files of the test.
    private let folder: WorkFolder
    /// The app with its demo song.
    private let app: AppModel

    /// Prepares an app without any data.
    init() throws {
        folder = try WorkFolder()
        app = AppModel(store: FileStore(folder: folder.url.appending(path: "Store")))
    }

    @Test("[SR-0b4618/AK-wq7f] pulls the notes aside and leaves the song as it is")
    func pullsNotes() async throws {
        await app.start()
        let practice: PracticeModel = try #require(app.practice)
        practice.send(.togglePlayback)
        #expect(!app.canPullNotes(from: Self.edge, in: Self.size))
        app.closeHints()
        #expect(app.canPullNotes(from: Self.edge, in: Self.size))

        app.pullNotes(to: 100)
        #expect(app.isLibraryVisible)
        #expect(practice.island.isLocked)
        app.releaseNotes(goesAside: false)
        #expect(!app.isLibraryVisible)
        // A control below the finger hears only now that it is gone.
        #expect(app.slide.hasFinger)
        app.freeControls()
        #expect(!app.slide.hasFinger)
        #expect(!practice.island.isLocked)

        app.pullNotes(to: 700)
        app.releaseNotes(goesAside: true)
        #expect(app.isLibraryOpen)
        #expect(app.slide.distance == 0)
        #expect(app.practice === practice)
        #expect(practice.session.isPlaying)
        #expect(!app.canPullNotes(from: Self.edge, in: Self.size))
        practice.stop()
    }

    @Test("[SR-0b4618/AK-nqqz] shows the check of the notes as the page after them")
    func showsCheckAfterNotes() async {
        await app.start()
        app.settings.openSong = .init()

        app.checkNotes()
        #expect(app.isLibraryOpen)
        #expect(app.slide.isForward)
        app.libraryPages = []
        #expect(!app.isLibraryOpen)

        app.isLibraryOpen = true
        #expect(!app.slide.isForward)
    }
}
