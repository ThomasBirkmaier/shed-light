import Testing

@testable import PracticeCore

/// Checks what the app tells about a song after its import.
@Suite
struct ImportReportTests {
    /// Returns the hints about a file with this track.
    private static func hints(_ events: [MIDISketch.Event]) throws -> [ImportReport.Hint] {
        let score = try MIDIImporter(drumMap: .generalMIDI).score(from: MIDISketch(tracks: [events]).bytes)
        return ImportReport(of: Song(score: score, audioDuration: nil, edits: .unchanged)).hints
    }

    @Test("[SR-f147aa/AK-z2fg] tells what the song holds")
    func facts() {
        var sketch = Sketch.threeSections
        sketch.bars[0] = Sketch.rest
        sketch.tempos = [0: 90, 8: 180]
        let report = ImportReport(of: sketch.song)

        #expect(report.firstStroke == ReportedPlace(of: sketch.start(ofBar: 1), in: sketch.song))
        #expect(report.firstStroke?.bar == 2)
        #expect(report.firstStroke?.beat == 1)
        #expect(report.strokeCount == sketch.song.notes.count)
        #expect(report.barCount == 24)
        #expect(report.practiceBarCount == 24)
        #expect(report.timeSignatures == [.standard])
        #expect(report.tempoCount == 2)
        #expect(report.beatsPerMinute.lowerBound.rounded() == 90)
        #expect(report.beatsPerMinute.upperBound.rounded() == 180)
        #expect(report.sectionCount == 3)
        #expect(report.fillCount == 2)
    }

    @Test("[SR-f147aa/AK-d6ft] names the place of the first stroke as a music program does")
    func firstStroke() {
        let bar: Sketch.Bar = [.snare: "-----X----------"]
        let place = ImportReport(of: Sketch(bars: [Sketch.rest, bar]).song).firstStroke

        #expect(place?.bar == 2)
        #expect(place?.beat == 2)
        #expect(place?.ticksAfterBeat == Position.ticksPerSixteenth)
    }

    @Test("[SR-8493a4/AK-csbn] has no hint about a complete song")
    func completeSong() {
        #expect(ImportReport(of: Sketch.threeSections.song).hints.isEmpty)
    }

    @Test("[SR-8493a4/AK-hcxc] tells what the file does not name")
    func assumedStart() throws {
        let hints = try Self.hints([
            .note(36, at: 0), .tempo(400_000, at: 480), .meter(3, power: 2, at: 1_920)
        ])

        #expect(hints.contains(.assumedTempo))
        #expect(hints.contains(.assumedTimeSignature))
    }

    @Test("[SR-8493a4/AK-zrfv] names the bars that a time signature cuts short")
    func cutBar() throws {
        let hints = try Self.hints([
            .tempo(400_000, at: 0), .meter(4, power: 2, at: 0), .meter(3, power: 2, at: 2_400),
            .note(36, at: 2_400)
        ])

        #expect(hints.contains(.cutBars([2])))
    }

    @Test("[SR-8493a4/AK-frbr] counts the markers behind the end of the song")
    func lateMarkers() {
        var sketch = Sketch(bars: Sketch.phrase + [Sketch.rest, Sketch.rest])
        sketch.markers = [0: "Verse", 9: "Late"]

        #expect(ImportReport(of: sketch.song).hints == [.ignoredMarkers(1)])
    }

    @Test("[SR-8493a4/AK-mm46] tells when the song has no markers and no fills")
    func missingParts() {
        #expect(ImportReport(of: Sketch(bars: Sketch.plainPhrase).song).hints == [.noMarkers, .noFills])
    }

    @Test("[SR-8493a4/AK-zqbk] names the keys without an instrument")
    func unknownKeys() throws {
        let hints = try Self.hints([.note(36, at: 0), .note(60, at: 0), .note(60, at: 480)])

        #expect(hints.contains(.unknownKeys([60: 2])))
    }
}
