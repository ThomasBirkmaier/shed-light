import PracticeCore
import SwiftUI
import Testing
import UIKit

@testable import ShedLight

/// Checks that the pages of the library on the screen follow what the app does.
@Suite("Library on the screen")
struct LibraryScreenTests {
    /// The page that changes a song, in an app that is on the screen or in the background.
    private struct EditorPage: View {
        /// The state of the app.
        let app: AppModel
        /// The song.
        let song: LibrarySong
        /// Where the app is.
        let phase: ScenePhase

        var body: some View {
            SongEditor(app: app, song: song)
                .environment(\.scenePhase, phase)
        }
    }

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

    /// Puts a view on the screen.
    private func show(_ controller: UIViewController) throws -> UIWindow {
        let scenes: [UIWindowScene] = UIApplication.shared.connectedScenes.compactMap { scene in
            scene as? UIWindowScene
        }
        let window: UIWindow = .init(windowScene: try #require(scenes.first))
        window.rootViewController = controller
        window.isHidden = false
        return window
    }

    /// Finds the first field for text in a view, or returns nothing if there is none.
    private func textField(in view: UIView) -> UITextField? {
        view as? UITextField ?? view.subviews.lazy.compactMap { part in textField(in: part) }.first
    }

    @Test("[SR-34a996/AK-d5zn] shows new songs instead of the page that is open on the screen")
    func showsNewSongs() async throws {
        await app.start()
        try await handOver("Song.mid")
        await app.takeSongs()
        let window: UIWindow = try show(UIHostingController(rootView: LibraryScreen(app: app)))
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

    @Test("[SR-be3d20/AK-b2fb] keeps a title that the drummer still types when the app leaves the screen")
    func keepsTypedTitle() async throws {
        await app.start()
        try await handOver("Song.mid")
        await app.takeSongs()
        let song: LibrarySong = try #require(app.shelf?.library.songs.first)
        let editor: UIHostingController<EditorPage> = .init(
            rootView: EditorPage(app: app, song: song, phase: .active)
        )
        let window: UIWindow = try show(editor)
        defer { window.isHidden = true }
        window.makeKey()
        try await Task.sleep(for: Self.moment)
        let field: UITextField = try #require(textField(in: editor.view))
        #expect(field.becomeFirstResponder())
        field.insertText(" two")
        try await Task.sleep(for: Self.moment)
        let typed: String = try #require(field.text)
        #expect(typed != song.title)
        #expect(app.title == song.title)

        editor.rootView = EditorPage(app: app, song: song, phase: .background)
        try await Task.sleep(for: Self.moment)

        // The app ends in the background without another word, so only what is stored by now counts.
        let next: SongShelf = try .init(store: FileStore(folder: folder.url.appending(path: "Store")))
        #expect(next.library.songs.map(\.title) == [typed])
    }
}
