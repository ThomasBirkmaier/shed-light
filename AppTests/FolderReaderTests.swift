import Foundation
import SongFolder
import Testing

@testable import ShedLight

/// Checks what the app learns about the files in its folder.
@Suite("Files in the folder")
struct FolderReaderTests {
    /// The files of the test.
    private let folder: WorkFolder
    /// Reads the folder.
    private let reader: FolderReader

    /// Prepares an empty folder.
    init() throws {
        folder = try WorkFolder()
        reader = FolderReader(root: folder.url)
    }

    @Test("[SR-0cb152/AK-r5ds] finds the files of songs in all folders and nothing else")
    func findsFiles() async throws {
        let songs: Set<String> = ["Album/Song.mid", "Song.wav", "Kit.AD2Map"]
        for path: String in songs.union(["Notes.txt", ".Hidden.mid", ".Trash/Old.mid"]) {
            try folder.write([1, 2, 3], to: path)
        }

        let files: [FolderFile] = try await reader.look().files

        #expect(Set(files.map(\.place.path)) == songs)
        #expect(files.allSatisfy { file in file.isHere && file.version.size == 3 })
    }

    @Test("reads a folder under both names that the system has for it")
    func acceptsOtherSpelling() async throws {
        let file: URL = try folder.write([1], to: "Song.mid")
        let path: String = folder.url.path(percentEncoded: false)
        let other: FolderReader = .init(root: URL(filePath: "/private\(path)"))

        #expect(await other.files(at: [file]).map(\.place.path) == ["Song.mid"])
        #expect(await reader.files(at: [URL(filePath: "/other/Song.mid")]).isEmpty)
    }

    @Test("[SR-0cb152] finds a file once, however often the system names it")
    func findsFileOnce() async throws {
        let file: URL = try folder.write([1], to: "Song.mid")

        #expect(await reader.files(at: [file, file]).map(\.place.path) == ["Song.mid"])
    }

    @Test("[SR-b96acc/AK-v5y7] copies a file only in the version that it knows")
    func copiesKnownVersion() async throws {
        try folder.write([1, 2, 3], to: "Song.mid")
        let file: FolderFile = try #require(try await reader.look().files.first)
        let target: URL = folder.url.appending(path: "Copies")

        let copy: URL = try await reader.copy(file, into: target)
        #expect(try Data(contentsOf: copy) == Data([1, 2, 3]))

        try folder.write([1, 2, 3, 4], to: "Song.mid")
        await #expect(throws: FolderError.changed) {
            try await reader.copy(file, into: target.appending(path: "Second"))
        }
    }
}
