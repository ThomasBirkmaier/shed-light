import Testing

@testable import PracticeCore

/// Checks that a song which the drummer has already opens as it was.
@Suite
struct StoredSongTests {
    /// The record of a song that a former version of the app stored.
    private static let stored: String = """
        {
            "version": 4, "tempoRatio": 0.75, "otherTempoRatio": 0.75, "position": 430080,
            "placement": {
                "leadIn": 122880, "audioOffset": 0.02, "start": 4.02, "source": "byHand", "measuredStart": 4,
                "origin": {"start": 4, "source": "measured"}
            },
            "loops": {
                "marking": {"range": [368640, 491520], "isOn": true}, "isSectionLast": false,
                "section": {"start": 122880, "isOn": false}
            },
            "edits": {"addedMarkers": [{"position": 614400, "name": "Quiet"}], "removedMarkers": []}
        }
        """

    @Test("[SR-223073/AK-gqvz] opens a song with everything where the app stored it", arguments: [0x99, 0x90])
    func storedPlace(status: UInt8) throws {
        let strokes = (0..<64).map { index in
            MIDISketch.Event(tick: index * 480, bytes: [status, index.isMultiple(of: 2) ? 36 : 38, 100])
        }
        let bytes = MIDISketch(format: 1, tracks: [[.marker("Verse", at: 0)], strokes]).bytes
        let record = try StorageTests.read(SongRecord.self, Self.stored)
        let song = Song(
            file: try MIDIImporter(drumMap: .generalMIDI).score(from: bytes),
            placement: record.placement,
            audioDuration: nil,
            edits: record.edits
        )
        let session = PracticeSession(song: song, record: record, settings: .standard)

        #expect(session.record == record)
        #expect(song.notes.count == strokes.count)
        #expect(song.firstStrokeBar == 2)
        #expect(song.sections.map(\.bars) == [0..<2, 2..<10, 10..<18])
        #expect(session.loopBars == 6..<8)
        #expect(session.position.ticks == 430_080)
        #expect(song.placement.audioOffset == 0.02)
    }
}
