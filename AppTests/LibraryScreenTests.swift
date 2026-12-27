import SwiftUI
import Testing
import UIKit

@testable import ShedLight

/// Checks that the pages of the library on the screen follow what the app does.
@Suite("Library on the screen")
struct LibraryScreenTests {
    /// How long the screen gets to follow, which covers the movement from one page to the next.
    private static let moment: Duration = .seconds(1)

    /// The files of the test.
    private let folder: WorkFolder
    /// The app that the screen shows.
    private let app: AppModel

    /// Prepares an app without any data.
    init() throws {
        folder = try WorkFolder()
        app = AppModel(store: FileStore(folder: folder.url.appending(path: "Store")))
    }

    /// Hands a file over to the app, as another app does it.
    private func handOver(_ name: String) async throws {
        await app.receive([try folder.write(MIDIFile.bytes(bars: 8, keys: []), to: name)])
    }

    @Test("[SR-34a996/AK-d5zn] shows new songs instead of the page that is open on the screen")
    func showsNewSongs() async throws {
        await app.start()
        try await handOver("Song.mid")
        await app.takeSongs()
        let scenes: [UIWindowScene] = UIApplication.shared.connectedScenes.compactMap { scene in
            scene as? UIWindowScene
        }
        let window: UIWindow = .init(windowScene: try #require(scenes.first))
        window.rootViewController = UIHostingController(rootView: LibraryScreen(app: app))
        window.isHidden = false
        defer { window.isHidden = true }
        app.isLibraryOpen = true
        app.libraryPages = [.song(try #require(app.settings.openSong))]
        try await Task.sleep(for: Self.moment)

        try await handOver("Next.mid")
        try await Task.sleep(for: Self.moment)

        #expect(app.libraryPages.map(\.isNewFiles) == [true])
        #expect(app.tray?.ready.map(\.title) == ["Next"])

        await app.takeSongs()
        try await Task.sleep(for: Self.moment)

        #expect(app.libraryPages.isEmpty)
        #expect(app.tray == nil)
    }
}
