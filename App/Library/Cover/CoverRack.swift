import Foundation
import Observation
import PracticeCore

/// The covers of all songs: the pictures that they have, and the discs that the app draws from their notes.
///
/// The app reads and draws them away from the main thread.
@Observable
final class CoverRack {
    /// Everything of a song from which its disc follows.
    private struct DiscSource: Equatable {
        /// The state of the files.
        let fileChanges: Int
        /// The drum of each key.
        let drumMap: DrumMap
    }

    /// The number of covers beside each other on the cover of a playlist.
    static let columnCount: Int = 2

    /// The discs that are ready.
    private(set) var covers: [LibrarySong.ID: SongCover] = [:]
    /// The pictures of the drummer that are ready, by their names in the library.
    private(set) var pictures: [UUID: CoverPicture] = [:]
    /// The pictures in the recordings of the songs.
    private(set) var recordedPictures: [LibrarySong.ID: CoverPicture] = [:]
    /// The disc of the song that comes with the app.
    @ObservationIgnored let demo: SongCover = .init(
        Song(file: DemoSong.score, placement: .unmeasured, audioDuration: nil, edits: .unchanged)
    )
    /// The state of the files in which the app looked for a picture, because it needs to look only once.
    @ObservationIgnored private var searchedFiles: [LibrarySong.ID: Int] = [:]
    /// What the app drew the discs from, because reading the notes of all songs again takes long.
    @ObservationIgnored private var drawnSources: [LibrarySong.ID: DiscSource] = [:]

    /// Tells whether each song has a cover, and the app has read each picture.
    func isComplete(for library: Library) -> Bool {
        library.songs.allSatisfy { song in covers[song.id] != nil }
            && library.pictures.allSatisfy { picture in pictures[picture] != nil }
    }

    /// Reads new pictures, draws the discs of new songs, and again those of songs whose notes may have changed.
    func update(from shelf: SongShelf) async {
        await readPictures(from: shelf)
        for song: LibrarySong in shelf.library.songs {
            let source: DiscSource? = discSource(of: song.id, from: shelf)
            // A song that the app cannot read keeps an empty cover, and tells the reason when the drummer opens it.
            let cover: SongCover? =
                source == drawnSources[song.id] ? covers[song.id] : try? await shelf.cover(of: song.id)
            await readRecording(of: song.id, from: shelf)
            guard !Task.isCancelled else {
                return
            }
            if let cover: SongCover, covers[song.id] != cover {
                covers[song.id] = cover
            }
            drawnSources[song.id] = cover == nil ? nil : source
        }
    }

    /// Shows a picture at once that the drummer has just given to an album or a song.
    func show(_ picture: CoverPicture, as name: UUID) {
        pictures[name] = picture
    }

    /// Finds out what the disc of a song follows from now, or returns nothing if the app cannot read the song.
    private func discSource(of song: LibrarySong.ID, from shelf: SongShelf) -> DiscSource? {
        (try? shelf.record(of: song)).map { record in
            DiscSource(
                fileChanges: shelf.fileChanges[song, default: 0],
                drumMap: record.drumMap ?? shelf.library.drumMap
            )
        }
    }

    /// Reads the pictures that the drummer gave to albums and songs, and forgets those that nothing uses any more.
    private func readPictures(from shelf: SongShelf) async {
        let used: Set<UUID> = shelf.library.pictures
        for old: UUID in pictures.keys where !used.contains(old) {
            pictures[old] = nil
        }
        for new: UUID in used where pictures[new] == nil {
            // Without its file an album has the same cover as before the drummer chose one.
            if let file: Data = try? shelf.picture(new), let picture: CoverPicture = await .read(file) {
                pictures[new] = picture
            }
        }
    }

    /// Reads the picture in the recording of a song, unless the app knows it already.
    private func readRecording(of song: LibrarySong.ID, from shelf: SongShelf) async {
        let state: Int = shelf.fileChanges[song, default: 0]
        guard searchedFiles[song] != state else {
            return
        }
        let picture: CoverPicture? = await shelf.recordedPicture(of: song)
        guard !Task.isCancelled else {
            return
        }
        searchedFiles[song] = state
        if recordedPictures[song] != picture {
            // The songs of an album mostly carry the same picture, which then takes its room only once.
            recordedPictures[song] = recordedPictures.values.first { known in known == picture } ?? picture
        }
    }

    /// What the cover of a song shows; without a song it is the one that comes with the app.
    func art(of song: LibrarySong.ID?, in library: Library) -> CoverArt {
        let album: Album? = song.flatMap(library.album(of:))
        let names: [UUID] = song.map(library.pictures(ofSong:)) ?? []
        let chosen: CoverPicture? = names.lazy.compactMap { name in self.pictures[name] }.first
        return CoverArt(
            picture: chosen ?? song.flatMap { song in recordedPictures[song] }
                ?? album.flatMap(recordedPicture(on:)),
            cover: song.map { song in covers[song] } ?? demo,
            look: look(of: album, in: library)
        )
    }

    /// What the cover of an album shows: its picture, or else its songs, one after the other.
    func art(of album: Album, in library: Library) -> CoverArt {
        CoverArt(
            picture: album.picture.flatMap { name in pictures[name] } ?? recordedPicture(on: album),
            cover: disc(of: album.songs),
            look: look(of: album, in: library)
        )
    }

    /// What the cover of a playlist shows of its songs: one cover for the square, or four for its quarters.
    ///
    /// The pictures come first. A cover comes again only if there are not enough different ones, and then not beside
    /// itself.
    func arts(of songs: [LibrarySong.ID], in library: Library) -> [CoverArt] {
        var withPicture: [CoverArt] = []
        var others: [CoverArt] = []
        for song: LibrarySong.ID in songs {
            let art: CoverArt = art(of: song, in: library)
            if art.picture == nil {
                others.append(art)
            } else if !withPicture.contains(where: { other in other.picture == art.picture }) {
                withPicture.append(art)
            }
        }
        let arts: [CoverArt] = withPicture + others
        guard arts.count > 1 else {
            return arts
        }
        let columns: Range<Int> = 0..<Self.columnCount
        // Two covers change places from row to row, so that each one stands at two corners.
        let step: Int = arts.count == columns.count ? 1 : columns.count
        return columns.flatMap { row in
            columns.map { column in arts[(row * step + column) % arts.count] }
        }
    }

    /// What the cover of an artist or a playlist shows: all songs, one after the other.
    func art(of songs: [LibrarySong.ID], in library: Library) -> CoverArt {
        CoverArt(
            picture: nil,
            cover: disc(of: songs),
            look: look(of: songs.first.flatMap(library.album(of:)), in: library)
        )
    }

    /// Finds the picture in the recordings of an album: that of the first song that has one.
    private func recordedPicture(on album: Album) -> CoverPicture? {
        album.songs.lazy.compactMap { song in self.recordedPictures[song] }.first
    }

    /// Joins the discs of some songs.
    private func disc(of songs: [LibrarySong.ID]) -> SongCover? {
        SongCover(joining: songs.compactMap { song in covers[song] })
    }

    /// Chooses the colors by the place of an album in the library.
    private func look(of album: Album?, in library: Library) -> CoverLook {
        CoverLook(ofAlbumAt: album.flatMap(library.albums.firstIndex(of:)))
    }
}
