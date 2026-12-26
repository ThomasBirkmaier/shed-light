import PracticeCore
import Testing

@testable import ShedLoop

/// Checks what the covers of songs, albums and playlists show.
@Suite("Covers")
struct CoverTests {
    /// The number of quarter notes in the song of the tests.
    private static let beatCount: Int = 48

    /// Writes a song in 4/4 with one stroke on each quarter note.
    ///
    /// - Parameter instruments: The drums of the parts of the song; the parts are equally long.
    /// - Returns: The song.
    private func song(_ instruments: [DrumInstrument]) -> PracticeCore.Song {
        let partLength: Int = Self.beatCount / instruments.count
        let notes: [DrumNote] = (0..<Self.beatCount).map { beat in
            DrumNote(
                position: PracticeCore.Position(ticks: beat * PracticeCore.Position.ticksPerQuarter),
                instrument: instruments[beat / partLength],
                velocity: 100
            )
        }
        let score: Score = .init(
            notes: notes,
            tempoChanges: [],
            meterChanges: [],
            markers: [],
            source: .unknown
        )
        return PracticeCore.Song(file: score, placement: .unmeasured, audioDuration: nil, edits: .unchanged)
    }

    /// Returns the steps of a ring in which the drum plays.
    private func steps(of ring: SongCover.Ring, on cover: SongCover) -> [Int] {
        cover.rings[ring.rawValue].enumerated().filter { step in step.element > 0 }.map(\.offset)
    }

    @Test(
        "[SR-c18511/AK-k3wd] draws each part of the drum kit on a ring of its own, once around for the song")
    func drawsSong() throws {
        let cover: SongCover = .init(song([.kick, .crashLeft]))
        let half: Int = SongCover.stepCount / 2

        #expect(try #require(steps(of: .kick, on: cover).max()) < half)
        #expect(try #require(steps(of: .cymbals, on: cover).min()) >= half)
        #expect(steps(of: .snare, on: cover).isEmpty)
    }

    @Test("[SR-c18511/AK-p8rm] shows the songs of a list one after the other")
    func joinsSongs() throws {
        let half: Int = SongCover.stepCount / 2

        let cover: SongCover = try #require(
            SongCover(joining: [SongCover(song([.snare])), SongCover(song([.ride]))])
        )

        #expect(try #require(steps(of: .snare, on: cover).max()) < half)
        #expect(try #require(steps(of: .ride, on: cover).min()) >= half)
        #expect(SongCover(joining: []) == nil)
    }

    @Test(
        "[SR-c18511/AK-g2nf] gives albums beside each other different colors, and all their songs the same one"
    )
    func colorsAlbums() {
        let summary: SongSummary = .init(of: song([.kick]))
        var library: Library = .empty
        let names: [String] = ["First", "Second", "Third"]
        for name: String in names {
            let album: Album.ID = library.album(named: name)
            _ = library.importSong(fileName: "Song", summary: summary, into: album)
        }
        let rack: CoverRack = .init()

        let looks: [CoverLook] = library.albums.map { album in rack.art(of: album.songs, in: library).look }

        #expect(Set(looks).count == names.count)
        #expect(library.songs.map { song in rack.art(of: song.id, in: library).look } == looks)
    }

    @Test("keeps every drum on a small cover, which has fewer rings")
    func shrinks() {
        let cover: SongCover = .init(song([.kick, .snare, .hiHatClosed, .crashLeft]))

        let playing: [Bool] = cover.small.rings.map { ring in ring.contains { strength in strength > 0 } }

        #expect(playing == [true, true, false, true])
    }
}
