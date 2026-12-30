import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks what happens when the drummer chooses a picture for an album.
@Suite("Choice of a picture")
struct PictureChoiceTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// The app.
    private let app: AppModel
    /// The library.
    private let shelf: SongShelf
    /// The only album.
    private let owner: CoverOwner

    /// Starts an app with an album.
    init() async throws {
        folder = try WorkFolder()
        app = AppModel(store: FileStore(folder: folder.url.appending(path: "Store")))
        await app.start()
        app.changeLibrary { library in _ = library.album(named: "Live") }
        shelf = try #require(app.shelf)
        owner = .album(try #require(shelf.library.albums.first).id)
    }

    @Test("[SR-afbc2e/AK-d5tr] tells that a file is not a picture, and changes no cover")
    func refusesOtherFiles() async throws {
        let picture: URL = try folder.write(PictureFile.bytes(shade: 90), to: "Cover.bmp")
        let text: URL = try folder.write(Array("Not a picture".utf8), to: "Notes.jpg")

        await app.choosePicture(for: owner) { try await CoverPicture.cut(fromFile: picture) }
        let chosen: Set<UUID> = shelf.library.pictures
        #expect(app.problem == nil)
        #expect(chosen.count == 1)
        // The cover has the picture at once, before the app reads its file again.
        #expect(Set(app.covers.pictures.keys) == chosen)

        await app.choosePicture(for: owner) { try await CoverPicture.cut(fromFile: text) }
        #expect(app.problem?.message.contains("JPEG") == true)
        #expect(shelf.library.pictures == chosen)
    }

    @Test("[SR-afbc2e/AK-cyvr] lets no slow picture replace what the drummer decided in the meantime")
    func forgetsSlowPicture() async throws {
        let first: CoverPicture? = await .cut(from: Data(PictureFile.bytes(shade: 40)))
        let second: CoverPicture? = await .cut(from: Data(PictureFile.bytes(shade: 200)))

        await app.choosePicture(for: owner) {
            // The first photo is still on its way from iCloud.
            await app.choosePicture(for: owner) { second }
            return first
        }
        let chosen: UUID = try #require(shelf.library.pictures.first)
        #expect(app.covers.pictures[chosen] == second)
        #expect(app.pictureChoices.isEmpty)

        await app.choosePicture(for: owner) {
            app.removePicture(of: owner)
            return first
        }
        #expect(shelf.library.pictures.isEmpty)
        #expect(app.problem == nil)
    }
}
