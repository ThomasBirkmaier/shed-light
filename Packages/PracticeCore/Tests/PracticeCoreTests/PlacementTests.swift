import Testing

@testable import PracticeCore

/// Checks where the MIDI file of a song lies in its recording.
@Suite
struct PlacementTests {
    /// The error in seconds that calculating can bring.
    private static let tolerance: Double = 1e-6

    /// The error in seconds with which the app can find a recording.
    private static let audibleError: Double = 0.005

    private static let fast: Sketch = .fastSections

    /// Returns the song of a MIDI file that starts at the given second of the recording.
    private static func placed(_ file: Score, startingAt second: Double, audioDuration: Double?) -> Song {
        Song(
            file: file,
            placement: SongPlacement(
                startOfStrokes: second,
                in: file,
                source: .measured,
                measuredStart: second
            ),
            audioDuration: audioDuration,
            edits: .unchanged
        )
    }

    /// Returns the song after the drummer moved its strokes.
    private static func moved(_ song: Song, by shift: StrokeShift) -> Song {
        song.with(edits: .unchanged, placement: song.placement.moving(shift, in: song.file))
    }

    @Test("[SR-7c8327/AK-jgh0] puts whole bars before the MIDI file")
    func wholeBars() {
        let song = Self.placed(Self.fast.score, startingAt: 4.6, audioDuration: nil)

        #expect(song.firstStrokeBar == 3)
        #expect(abs(song.placement.audioOffset - 0.1) < Self.tolerance)
    }

    @Test("[SR-7c8327/AK-psht] puts no bar before a file that starts with the music", arguments: [0.1, -1])
    func noBars(second: Double) {
        let song = Self.placed(Self.fast.score, startingAt: second, audioDuration: nil)

        #expect(song.firstStrokeBar == 0)
        #expect(song.placement.audioOffset == second)
        #expect(song.score == Self.fast.score)
    }

    @Test("[SR-7c8327/AK-gvw3] covers a part of a bar with a whole one")
    func partOfBar() {
        let song = Self.placed(Self.fast.score, startingAt: 3.75, audioDuration: nil)

        #expect(song.firstStrokeBar == 3)
        #expect(song.placement.audioOffset == -0.75)
    }

    @Test(
        "[SR-7c8327/AK-c9jh] tells whether the empty bars still cover the recording before the MIDI file",
        arguments: [(6, -1_700...400), (0, -5_000...400)] as [(Double, ClosedRange<Int>)]
    )
    func coveringBars(second: Double, fitting: ClosedRange<Int>) {
        let song = Self.placed(Self.fast.score, startingAt: second, audioDuration: nil)
        for milliseconds in [-1_800, -1_700, -10, 0, 10, 400, 600, 4_000] {
            let moved = Self.moved(song, by: .milliseconds(milliseconds))
            let again = Self.moved(moved, by: .bars(0))

            #expect(moved.placement.leadIn == song.placement.leadIn)
            #expect(moved.hasFittingEmptyBars == fitting.contains(milliseconds))
            #expect(again.hasFittingEmptyBars)
            #expect(abs(again.placement.start - moved.placement.start) < Self.tolerance)
        }
    }

    @Test(
        "[SR-7c8327/AK-tm57] gives a short rest before a bar no bar",
        arguments: [90, 100, 110, 133, 150, 180]
    )
    func shortRest(tempo: Int) {
        let score = Sketch(bars: Sketch.phrase, tempos: [0: tempo]).score
        let bar = score.tempoMap.seconds(at: Position(ticks: TimeSignature.standard.ticksPerBar))
        for bars in 0...20 {
            let song = Self.placed(score, startingAt: 0.15 + Double(bars) * bar, audioDuration: nil)

            #expect(song.firstStrokeBar == bars)
            #expect(abs(song.placement.audioOffset - 0.15) < Self.tolerance)
        }
    }

    @Test("[SR-7c8327/AK-kjcn] puts no bars before a MIDI file that starts too late")
    func tooLong() {
        var notes = Self.fast.score.notes
        notes.append(DrumNote(position: .maximum, instrument: .kick, velocity: 100))
        let long = Score(
            notes: notes,
            tempoChanges: Self.fast.score.tempoMap.changes,
            meterChanges: Self.fast.score.meterChanges,
            markers: [],
            source: .unknown
        )

        #expect(Self.placed(Self.fast.score, startingAt: 299, audioDuration: nil).firstStrokeBar == 200)
        #expect(Self.placed(Self.fast.score, startingAt: 301, audioDuration: nil).firstStrokeBar == 0)
        #expect(Self.placed(long, startingAt: 4.6, audioDuration: nil).firstStrokeBar == 0)
    }

    @Test("[SR-7c8327/AK-sfnt] moves everything in the MIDI file by the same distance")
    func everythingMoves() {
        var sketch = Self.fast
        sketch.bars += [Sketch.waltz, Sketch.waltz, Sketch.waltz, Sketch.waltz]
        sketch.tempos = [0: 160, 8: 90]
        let old = sketch.song
        let new = Self.placed(sketch.score, startingAt: 3, audioDuration: nil)
        let distance = 2 * TimeSignature.standard.ticksPerBar
        let strokes = old.notes.map { note in note.position.advanced(by: distance) }
        let fills = old.spots.map { spot in spot.id.start.advanced(by: distance) }

        #expect(new.notes.map(\.position) == strokes)
        #expect(new.spots.map(\.id.start) == fills)
        #expect(new.sections.map(\.name) == [nil, "Verse", "Chorus", "Verse"])
        #expect(new.sections.map(\.bars) == [0..<2, 2..<10, 10..<18, 18..<30])
        #expect(new.practiceBars.dropFirst(2).map(\.timeSignature) == old.practiceBars.map(\.timeSignature))
        #expect(new.practiceBars.prefix(2).map(\.timeSignature) == [.standard, .standard])
        #expect(new.tempoMap.changes.map(\.microsecondsPerQuarter) == [375_000, 666_666])
        #expect(new.tempoMap.changes.last?.position == sketch.start(ofBar: 10))
        #expect(abs(new.duration - old.duration - 3) < Self.tolerance)
    }

    @Test("[SR-7c8327/AK-g23p] uses the first ordinary time signature for the bars")
    func quarterStart() {
        let quarters = [Sketch.quarter, Sketch.quarter, Sketch.quarter, Sketch.quarter]
        let sketch = Sketch(bars: quarters + [Sketch.waltz, Sketch.waltz, Sketch.waltz, Sketch.waltz])
        let song = Self.placed(sketch.score, startingAt: 3.6, audioDuration: nil)

        #expect(song.bars.map(\.timeSignature.beats) == [3, 3, 3, 1, 1, 1, 1, 3, 3, 3, 3])
    }

    @Test("[SR-7c8327/AK-xr02] ends with the bar in which the recording ends")
    func songEnd() {
        let sketch = Sketch(bars: Sketch.phrase + Sketch.otherPhrase)
        let song = Self.placed(sketch.score, startingAt: 4.1, audioDuration: 48.1)

        #expect(song.practiceBars.count == 24)
    }

    @Test("[SR-7c8327/AK-b5gg] keeps the bars when it compares the recording again")
    func measuredAgain() {
        let song = Sketch.threeSections.song
        var recording = TestRecording(seconds: song.duration + 5)
        recording.play(song, shiftedBy: 4.108)
        let placement = SongPlacement(of: recording.alignment(with: song), for: song)
        let placed = song.with(edits: .unchanged, placement: placement)
        let again = SongPlacement(of: recording.alignment(with: placed), for: placed)

        #expect(placement.source == .measured)
        #expect(placement.leadIn == 2 * TimeSignature.standard.ticksPerBar)
        #expect(abs(placement.audioOffset - 0.108) <= Self.audibleError)
        #expect(again.source == .measured)
        #expect(again.leadIn == placement.leadIn)
        #expect(abs(again.audioOffset - 0.108) <= Self.audibleError)
    }

    @Test("[SR-8702bc/AK-ywq5] leaves the strokes where they are if it does not find them")
    func notFound() {
        let song = Self.placed(Self.fast.score, startingAt: 3.75, audioDuration: nil)
        let placement = SongPlacement(of: .unknown, for: song)

        #expect(placement.leadIn == song.placement.leadIn)
        #expect(placement.audioOffset == -0.75)
        #expect(placement.source == .notFound)
    }

    @Test("[SR-8702bc/AK-ywq5] still calls a place likely if another comparison does not find it")
    func likelyPlaceStays() {
        let likely = AudioAlignment(offset: 6, isFound: true, isReliable: false)
        let placement = SongPlacement(of: likely, for: Self.fast.song)

        #expect(SongPlacement(of: .unknown, for: Self.fast.song, after: placement) == placement)
    }

    @Test("[SR-8702bc/AK-mzcg] does not move strokes to a place that is not sure")
    func unsureAgain() {
        let song = Self.placed(Self.fast.score, startingAt: 3.75, audioDuration: nil)
        let moved = Self.moved(song, by: .milliseconds(20))
        let likely = AudioAlignment(offset: 7, isFound: true, isReliable: false)
        let again = SongPlacement(of: likely, for: song)
        let third = SongPlacement(of: likely, for: song, after: again)

        #expect(again.leadIn == song.placement.leadIn)
        #expect(again.audioOffset == song.placement.audioOffset)
        #expect(again.source == .unsure)
        #expect(third == again)
        #expect(SongPlacement(of: likely, for: moved) == moved.placement)
        #expect(SongPlacement(of: .unknown, for: moved) == moved.placement)
    }

    @Test("[SR-d487f2/AK-v49k] keeps the distance by which the drummer moved the strokes")
    func handStays() {
        let song = Self.placed(Self.fast.score, startingAt: 3.75, audioDuration: nil)
        let moved = Self.moved(song, by: .milliseconds(20))
        let same = AudioAlignment(offset: -0.752, isFound: true, isReliable: true)
        let later = AudioAlignment(offset: 2.25, isFound: true, isReliable: true)
        let new = SongPlacement(of: later, for: moved)
        let alone = AudioAlignment(offset: 6.75, isFound: true, isReliable: true)

        #expect(SongPlacement(of: same, for: moved) == moved.placement)
        #expect(new.source == .byHand)
        #expect(new.leadIn == 5 * TimeSignature.standard.ticksPerBar)
        #expect(abs(new.audioOffset + 0.73) < Self.tolerance)
        #expect(new.measuredStart == 6.75)
        #expect(SongPlacement(of: alone, for: Self.fast.song, after: moved.placement) == new)
    }

    @Test("[SR-d487f2/AK-y06b] places the strokes at the first place that is sure")
    func firstMeasure() {
        let moved = Self.moved(Self.fast.song, by: .bars(3))
        let sure = AudioAlignment(offset: 0.1, isFound: true, isReliable: true)
        let placement = SongPlacement(of: sure, for: moved)

        #expect(moved.placement.source == .byHand)
        #expect(placement.source == .measured)
        #expect(placement.leadIn == moved.placement.leadIn)
        #expect(abs(placement.audioOffset - 0.1) < Self.tolerance)
    }

    @Test(
        "[SR-d487f2/AK-x7m2] [SR-d487f2/AK-jqb9] keeps only a small shift of strokes that the app had lost",
        arguments: [.unknown, AudioAlignment(offset: 3, isFound: true, isReliable: false)]
    )
    func placedAnew(second: AudioAlignment) {
        let song = Self.placed(Self.fast.score, startingAt: 6, audioDuration: nil)
        let doubted = song.with(edits: .unchanged, placement: SongPlacement(of: second, for: song))
        let sure = AudioAlignment(offset: 7.5, isFound: true, isReliable: true)
        let shifts: [StrokeShift] = [.bars(1), .milliseconds(110), .milliseconds(20), .milliseconds(90)]
        let placements = shifts.map { shift in
            SongPlacement(of: sure, for: Self.fast.song, after: Self.moved(doubted, by: shift).placement)
        }

        #expect(placements.map(\.source) == [.measured, .measured, .byHand, .byHand])
        for (placement, start) in zip(placements, [7.5, 7.5, 7.52, 7.59]) {
            #expect(abs(placement.start - start) < Self.tolerance)
        }
    }

    @Test("[SR-8702bc/AK-nddf] keeps the strokes at their second if a new file has another tempo")
    func otherTempo() {
        let song = Self.placed(Self.fast.score, startingAt: 6, audioDuration: nil)
        let old = Self.moved(song, by: .milliseconds(20)).placement
        var slower = Self.fast
        slower.tempos = [0: 120]
        let waltz = Sketch(bars: [Sketch.waltz, Sketch.waltz, Sketch.waltz, Sketch.waltz], tempos: [0: 160])
        let likely = AudioAlignment(offset: 7, isFound: true, isReliable: false)
        let placements = [slower, waltz].map { sketch in
            SongPlacement(of: likely, for: sketch.song, after: old)
        }

        #expect(old.leadIn == 4 * TimeSignature.standard.ticksPerBar)
        #expect(placements.map(\.source) == [.byHand, .byHand])
        #expect(placements.map(\.leadIn) == [12, 18].map { quarters in quarters * Position.ticksPerQuarter })
        #expect(abs(placements[0].audioOffset - 0.02) < Self.tolerance)
        #expect(abs(placements[1].audioOffset + 0.73) < Self.tolerance)
    }

    @Test("[SR-8702bc/AK-gfkh] knows that a likely place is not sure")
    func unsurePlace() {
        let likely = AudioAlignment(offset: 0, isFound: true, isReliable: false)

        #expect(
            SongPlacement(of: likely, for: Self.fast.song)
                == SongPlacement(leadIn: 0, audioOffset: 0, source: .unsure)
        )
    }
}
