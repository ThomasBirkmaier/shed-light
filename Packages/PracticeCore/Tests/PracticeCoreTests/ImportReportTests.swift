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
    func completeSong() throws {
        let beats = (0..<30).map { beat in
            MIDISketch.Event.note(beat.isMultiple(of: 2) ? 36 : 38, at: beat * 480)
        }
        let fill = (0..<8).map { step in MIDISketch.Event.note(48, at: 14_400 + step * 120) }
        let start: [MIDISketch.Event] = [
            .tempo(400_000, at: 0), .meter(4, power: 2, at: 0), .marker("Verse", at: 0)
        ]

        #expect(try Self.hints(start + beats + fill).isEmpty)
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

    @Test("[SR-8493a4/AK-frbr] counts a marker that is nearer to the end of the song than to its last bar")
    func markerInLastBar() {
        let sketch = Sketch(bars: Sketch.phrase)
        func hints(quarters: Int) -> [ImportReport.Hint] {
            let place = sketch.song.end.advanced(by: -quarters * Position.ticksPerQuarter)
            let score = Score(
                notes: sketch.score.notes,
                tempoChanges: [],
                meterChanges: [],
                markers: [Marker(position: .zero, name: "Verse"), Marker(position: place, name: "End")],
                source: .unknown
            )
            return ImportReport(of: Song(score: score, audioDuration: nil, edits: .unchanged)).hints
        }

        #expect(hints(quarters: 1) == [.ignoredMarkers(1)])
        #expect(hints(quarters: 3).isEmpty)
    }

    @Test("counts a fill that only a section of the drummer shows")
    func fillOfAddedSection() {
        let busy = (0..<5).flatMap { _ in [Sketch.groove, Sketch.fill] }
        let sketch = Sketch(bars: busy + Sketch.phrase.suffix(6), markers: [0: "Verse"])
        let edited = PracticeSession.new(sketch.song)
            .after(.addSectionStart(sketch.start(ofBar: 10), name: "Solo"))

        #expect(ImportReport(of: sketch.song).hints == [.noFills])
        #expect(ImportReport(of: edited.song).fillCount == 1)
        #expect(ImportReport(of: edited.song).hints.isEmpty)
    }

    @Test("[SR-8493a4/AK-gff6] tells how many parts of the file count as drums")
    func ignoredParts() throws {
        let score = try MIDIImporter(drumMap: .generalMIDI)
            .score(
                from: MIDISketch(tracks: [
                    [.note(36, at: 0)], [.melodyNote(60, at: 0)], [.melodyNote(64, at: 0)]
                ]).bytes
            )
        let report = ImportReport(of: Song(score: score, audioDuration: nil, edits: .unchanged))

        #expect(report.partCount == 3)
        #expect(report.drumPartCount == 1)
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
