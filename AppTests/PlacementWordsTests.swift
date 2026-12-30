import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks what the app says about the place of the notes in a recording.
@Suite("Words for the place of the notes")
struct PlacementWordsTests {
    /// Returns a place that came about in some way.
    private func placement(from source: String) throws -> SongPlacement {
        let data: Data = .init(
            #"{"leadIn": 0, "audioOffset": 0, "start": 0, "measuredStart": 0, "source": "\#(source)"}"#.utf8
        )
        return try JSONDecoder().decode(SongPlacement.self, from: data)
    }

    /// Returns the words for a place that came about in some way.
    private func words(for source: String) throws -> PlacementWords? {
        PlacementWords(try placement(from: source))
    }

    /// Returns the words after the drummer has shifted the notes.
    private func words(after shift: StrokeShift) -> PlacementWords? {
        let table: MatchTable = .init()
        table.match.shift(by: shift)
        return PlacementWords(table.session.song.placement)
    }

    @Test("[SR-03b154/AK-f3nk] offers to confirm only a place that is not sure")
    func warns() throws {
        let measured: PlacementWords = try #require(try words(for: "measured"))
        #expect(measured.text == "The app lined up the notes by itself.")
        #expect(measured.warning == nil)
        #expect(measured.offer == nil)

        for source: String in ["unsure", "notFound"] {
            let unsure: PlacementWords = try #require(try words(for: source))
            #expect(unsure.warning != nil)
            #expect(unsure.offer == .confirm)
        }
        #expect(try words(for: "unmeasured") == nil)
    }

    @Test("[SR-c10db6/AK-t31j] tells how far the drummer has shifted the notes")
    func tellsShift() {
        #expect(words(after: .milliseconds(-82))?.text == "Set by hand: 82 ms earlier.")
        #expect(words(after: .milliseconds(1_250))?.text == "Set by hand: 1.25 s later.")
        #expect(words(after: .milliseconds(-82))?.offer == .undo)
        #expect(words(after: .milliseconds(0))?.text == "Checked by you.")
        #expect(words(after: .milliseconds(0))?.offer == nil)
    }

    @Test("[SR-03b154/AK-z4vp] asks for a check until the drummer has answered", arguments: [0, 5])
    func asksUntilAnswer(shift: Int) throws {
        var record: SongRecord = .new
        let song: Song = .init(
            file: DemoSong.score,
            placement: try placement(from: "unsure"),
            audioDuration: nil,
            edits: .unchanged
        )
        record.move(with: song)
        var session: PracticeSession = .init(song: song, record: record, settings: .standard)
        #expect(session.song.placement.needsCheck)
        #expect(SongSummary(of: session.song).needsCheck)
        _ = session.handle(.togglePlayback)
        #expect(session.isPlaying)
        #expect(session.song.placement.needsCheck)

        _ = session.handle(.moveStrokes(.milliseconds(shift)))

        #expect(!session.song.placement.needsCheck)
        #expect(!SongSummary(of: session.song).needsCheck)
    }
}
