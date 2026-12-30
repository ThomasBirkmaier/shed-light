import Testing

@testable import PracticeCore

/// Checks how songs, albums and performances belong together.
@Suite
struct LibraryTests {
    private static let summary = SongSummary(of: Sketch.threeSections.song)

    /// A library with two songs in an album and a single.
    private static let filled: Library = {
        var library = Library.empty
        let first = library.album(named: "First")
        _ = library.importSong(fileName: "One", summary: summary, into: first)
        _ = library.importSong(fileName: "Two", summary: summary, into: first)
        _ = library.importSong(fileName: "Three", summary: summary, into: nil)
        return library
    }()

    /// The album of this library.
    private static let album: Album.ID = filled.albums[0].id

    /// The songs of this library in the order of their import.
    private static let songs: [LibrarySong.ID] = filled.songs.map(\.id)

    @Test(
        "[SR-d5da82/AK-myxs] adds songs to an album in the order of their import, and the others as singles")
    func order() {
        let library = Self.filled

        #expect(library.albums.map(\.songs) == [[Self.songs[0], Self.songs[1]]])
        #expect(library.singles.map(\.id) == [Self.songs[2]])
        #expect(library.songs.map(\.title) == ["One", "Two", "Three"])
        #expect(library.songs(Self.songs.reversed()).map(\.title) == ["Three", "Two", "One"])
    }

    @Test("[SR-24dfa5/AK-jcbb] [SR-24dfa5/AK-ty4z] gives a song the new name of its files, but keeps its own")
    func newFileName() {
        var library = Self.filled
        library.rename(song: Self.songs[1], to: "Mine")
        library.renameFiles(of: Self.songs[0], to: "Uno", hasOwnTitle: false)
        library.renameFiles(of: Self.songs[1], to: "Dos", hasOwnTitle: false)
        library.renameFiles(of: Self.songs[2], to: "Tres", hasOwnTitle: true)

        #expect(library.songs.map(\.title) == ["Uno", "Mine", "Three"])
        #expect(library.songs.map(\.fileName) == ["Uno", "Dos", "Tres"])
    }

    @Test("[SR-d5da82/AK-pbww] moves a song within its album, to another one or out of all")
    func move() {
        var library = Self.filled
        library.move(Self.songs[1], to: Self.album, at: 0)
        library.move(Self.songs[2], to: Self.album, at: 99)
        library.move(Self.songs[0], to: nil, at: 0)

        #expect(library.albums.map(\.songs) == [[Self.songs[1], Self.songs[2]]])
        #expect(library.singles.map(\.id) == [Self.songs[0]])
    }

    @Test("[SR-d5da82/AK-kx6t] keeps one album for each name")
    func names() {
        var library = Self.filled
        let again = library.album(named: "First")
        library.rename(album: Self.album, to: "Debut")

        #expect(again == Self.album)
        #expect(library.albums.map(\.name) == ["Debut"])
        #expect(library.album(named: "First") != Self.album)
        #expect(library.albums.count == 2)
    }

    @Test("[SR-d5da82/AK-wt88] keeps the name of an album if another one has the new name")
    func takenName() {
        var library = Self.filled
        let second = library.album(named: "Second")
        let results = [
            library.rename(album: second, to: "First"), library.rename(album: second, to: "Second"),
            library.rename(album: second, to: "Third")
        ]

        #expect(results == [false, true, true])
        #expect(library.albums.map(\.name) == ["First", "Third"])
    }

    @Test("[SR-d5da82/AK-fkk0] keeps the songs of a removed album as singles")
    func removeAlbum() {
        var library = Self.filled
        library.remove(album: Self.album)

        #expect(library.albums.isEmpty)
        #expect(library.singles.map(\.id) == Self.songs)
    }

    @Test("[SR-d5da82/AK-krz1] keeps an album whose last song the drummer deletes or makes a single")
    func emptyAlbum() {
        var deleting = Self.filled
        var moving = Self.filled
        for song in Self.songs {
            deleting.remove(song: song)
            moving.move(song, to: nil, at: .max)
        }

        #expect(deleting.albums.map(\.name) == ["First"])
        #expect(deleting.albums.map(\.songs) == [[]])
        #expect(moving.albums.map(\.name) == ["First"])
        #expect(moving.albums.map(\.songs) == [[]])
    }

    @Test("[SR-2b507a/AK-yyhb] keeps a song when files with the same name come into the same album")
    func sameFile() {
        var library = Self.filled
        let newSummary = SongSummary(of: Sketch(bars: Sketch.phrase).song)
        library.rename(song: Self.songs[0], to: "The One")
        let again = library.importSong(fileName: "One", summary: newSummary, into: Self.album)
        let single = library.importSong(fileName: "Three", summary: newSummary, into: nil)

        #expect(again == Self.songs[0])
        #expect(single == Self.songs[2])
        #expect(library.songs.count == 3)
        #expect(library.song(Self.songs[0])?.title == "The One")
        #expect(library.song(Self.songs[0])?.summary == newSummary)
        #expect(library.song(Self.songs[1])?.summary == Self.summary)
    }

    @Test("[SR-2b507a/AK-hjfk] adds a song when files with a known name come into another album")
    func otherAlbum() {
        var library = Self.filled
        let other = library.importSong(
            fileName: "One",
            summary: Self.summary,
            into: library.album(named: "Second")
        )
        let single = library.importSong(fileName: "One", summary: Self.summary, into: nil)

        #expect(!Self.songs.contains(other))
        #expect(!Self.songs.contains(single))
        #expect(library.songs.count == 5)
    }

    @Test("replaces no song if two songs of the album have the name of the files")
    func ambiguousName() {
        var library = Self.filled
        let single = library.importSong(fileName: "One", summary: Self.summary, into: nil)
        library.move(single, to: Self.album, at: 0)
        let newSummary = SongSummary(of: Sketch(bars: Sketch.phrase).song)
        let candidates = library.songs(fromFiles: "One", in: Self.album).map(\.id)
        let new = library.importSong(fileName: "One", summary: newSummary, into: Self.album)

        #expect(candidates == [single, Self.songs[0]])
        #expect(!candidates.contains(new))
        #expect(library.songs(candidates).map(\.summary) == [Self.summary, Self.summary])
        #expect(library.songs(fromFiles: "One", in: Self.album).map(\.id) == candidates + [new])
    }

    @Test("[SR-a1fda6/AK-h91m] keeps the songs of a playlist in the chosen order, each one once")
    func gig() {
        var library = Self.filled
        let gig = library.addGig(named: "Spring")
        var other = Library.empty
        let stranger = other.importSong(fileName: "Four", summary: Self.summary, into: nil)
        library.setSongs([Self.songs[2], Self.songs[0], Self.songs[2], stranger], of: gig)
        library.rename(gig: gig, to: "Summer")

        #expect(library.gigs.map(\.songs) == [[Self.songs[2], Self.songs[0]]])
        #expect(library.gigs.map(\.name) == ["Summer"])
    }

    @Test("[SR-a1fda6/AK-c25q] takes a removed song out of its album and all playlists")
    func removeSong() {
        var library = Self.filled
        library.setSongs(Self.songs, of: library.addGig(named: "Spring"))
        library.remove(song: Self.songs[0])

        #expect(library.songs.map(\.id) == [Self.songs[1], Self.songs[2]])
        #expect(library.albums.map(\.songs) == [[Self.songs[1]]])
        #expect(library.gigs.map(\.songs) == [[Self.songs[1], Self.songs[2]]])
    }

    @Test("[SR-a1fda6/AK-f3gb] keeps the songs of a removed playlist")
    func removeGig() {
        var library = Self.filled
        let gig = library.addGig(named: "Spring")
        library.setSongs(Self.songs, of: gig)
        library.remove(gig: gig)

        #expect(library.gigs.isEmpty)
        #expect(library.songs.map(\.id) == Self.songs)
    }

    @Test(
        "[SR-95bed6/AK-bbfj] goes on with the next song of the list, the first one or the same one",
        arguments: [
            (.off, [1, 2, nil]), (.list, [1, 2, 0]), (.song, [0, 1, 2])
        ] as [(Repetition, [Int?])]
    )
    func nextSong(repetition: Repetition, next: [Int?]) {
        let following = Self.songs.map { song in repetition.song(after: song, in: Self.songs) }

        #expect(following == next.map { index in index.map { index in Self.songs[index] } })
    }

    @Test("[SR-95bed6/AK-mzfj] goes on after a song outside the list only with the same one")
    func strangeSong() {
        let list = [Self.songs[0], Self.songs[1]]
        let following = [Repetition.off, .list, .song].map { repetition in
            repetition.song(after: Self.songs[2], in: list)
        }

        #expect(following == [nil, nil, Self.songs[2]])
    }

    @Test("[SR-19d9ff/AK-d112] knows the length and the number of fills of a song")
    func summary() {
        #expect(Self.summary.duration == 48)
        #expect(Self.summary.fillCount == 2)
    }

    @Test("counts no fills in a song without fills")
    func noFills() {
        #expect(SongSummary(of: Sketch(bars: Sketch.plainPhrase).song).fillCount == 0)
    }

    @Test(
        "[SR-c1992d/AK-rjjz] points out a song whose place in the recording is not sure",
        arguments: zip(
            [.measured, .byHand, .unmeasured, .unsure, .notFound] as [PlacementSource],
            [false, false, false, true, true]
        )
    )
    func check(source: PlacementSource, needsCheck: Bool) {
        let placement = SongPlacement(leadIn: 0, audioOffset: 0, source: source)
        let song = Sketch.threeSections.song.with(edits: .unchanged, placement: placement)

        #expect(SongSummary(of: song).needsCheck == needsCheck)
    }

    @Test("[SR-c1992d/AK-pjzy] points out no song of an older version")
    func oldSummary() throws {
        let stored = try StorageTests.read(SongSummary.self, #"{"duration": 48, "fillCount": 2}"#)

        #expect(stored == Self.summary)
    }
}
