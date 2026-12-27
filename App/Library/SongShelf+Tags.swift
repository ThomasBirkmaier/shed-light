import Foundation
import PracticeCore
import SongFolder

/// What the recordings of the songs say about themselves.
extension SongShelf {
    /// Reads what the recording of a song says about itself.
    func tags(of id: LibrarySong.ID) async -> SongTags {
        guard let file: URL = taggedRecording(of: id) else {
            return SongTags()
        }
        return await .read(from: file)
    }

    /// Reads the picture that the recording of a song carries, or returns nothing if it has none.
    func recordedPicture(of id: LibrarySong.ID) async -> CoverPicture? {
        guard let file: URL = taggedRecording(of: id) else {
            return nil
        }
        return await .recorded(in: file)
    }

    /// Finds the place in an album that the number of a track gives to a new song.
    ///
    /// - Parameters:
    ///   - track: The number, or nothing if the recording does not name it.
    ///   - album: The name of the album, or nothing for a single song.
    /// - Returns: The place before the first song with a higher number, or nothing for the end of the album.
    func place(ofTrack track: Int?, inAlbumNamed album: String?) async -> Int? {
        guard let track: Int, let album: String else {
            return nil
        }
        for (place, song): (Int, LibrarySong) in library.songs(inAlbumNamed: album).enumerated() {
            if let other: Int = await tags(of: song.id).track, other > track {
                return place
            }
        }
        return nil
    }

    /// Finds the recording that tells about the song: that of the song itself, or else that of its drums.
    private func taggedRecording(of id: LibrarySong.ID) -> URL? {
        let files: SongFiles? = try? files(of: id)
        return files?.audio ?? files?.drums
    }
}
