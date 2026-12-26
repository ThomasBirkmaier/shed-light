import Testing

@testable import PracticeCore

/// Checks what the import takes from a MIDI file.
///
/// The files count 480 ticks in a quarter note.
@Suite
struct MIDIImporterTests {
    /// Reads a file with the given tracks and the drum map of General MIDI.
    private static func score(_ tracks: [MIDISketch.Event]...) throws -> Score {
        try MIDIImporter(drumMap: .generalMIDI)
            .score(from: MIDISketch(format: tracks.count > 1 ? 1 : 0, tracks: tracks).bytes)
    }

    /// Returns the place that lies this number of quarter notes after the start.
    private static func quarters(_ count: Double) -> Position { Position(sixteenths: count * 4) }

    @Test("[SR-208e6b/AK-n5px] places a stroke where the file has it")
    func place() throws {
        let score = try Self.score([.note(38, at: 720)])

        #expect(score.notes == [DrumNote(position: Self.quarters(1.5), instrument: .snare, velocity: 100)])
    }

    @Test("[SR-208e6b/AK-k3z2] keeps the silence before the first stroke")
    func silence() throws {
        let score = try Self.score([.note(36, at: 1_920), .note(38, at: 2_400)])

        #expect(score.notes.map(\.position) == [Self.quarters(4), Self.quarters(5)])
    }

    @Test("[SR-208e6b/AK-bvnf] joins what several tracks hold")
    func tracks() throws {
        let score = try Self.score(
            [.tempo(400_000, at: 0), .meter(3, power: 2, at: 0), .marker("Verse", at: 1_440)],
            [.note(36, at: 0)],
            [.note(38, at: 480)]
        )

        #expect(score.notes.map(\.instrument) == [.kick, .snare])
        #expect(score.tempoMap.changes == [TempoChange(position: .zero, microsecondsPerQuarter: 400_000)])
        #expect(
            score.meterChanges == [MeterChange(position: .zero, timeSignature: TimeSignature(quarters: 3))])
        #expect(score.markers == [Marker(position: Self.quarters(3), name: "Verse")])
    }

    @Test("[SR-208e6b/AK-dp79] reads strokes that share their first byte")
    func runningStatus() throws {
        let snare = MIDISketch.Event(tick: 480, bytes: [38, 90])
        let silent = MIDISketch.Event(tick: 960, bytes: [38, 0])
        let score = try Self.score([.note(36, at: 0), snare, silent])

        #expect(score.notes.map(\.instrument) == [.kick, .snare])
        #expect(score.notes.map(\.velocity) == [100, 90])
    }

    @Test("[SR-208e6b/AK-p2k5] keeps the time over content that is no stroke")
    func otherContent() throws {
        let text = MIDISketch.Event(tick: 100, bytes: [0xFF, 0x01, 2, 0x4F, 0x4B])
        let system = MIDISketch.Event(tick: 200, bytes: [0xF0, 3, 1, 2, 0xF7])
        let pedal = MIDISketch.Event(tick: 300, bytes: [0xB9, 4, 90])
        let program = MIDISketch.Event(tick: 400, bytes: [0xC9, 0])
        let file = MIDISketch(tracks: [[text, system, pedal, program, .note(36, at: 480)]])
        let header = 14
        let bytes =
            file.bytes.prefix(header) + MIDISketch.chunk("Else", [1, 2, 3]) + file.bytes.dropFirst(header)
        let score = try MIDIImporter(drumMap: .generalMIDI).score(from: Array(bytes))

        #expect(score.notes.map(\.position) == [Self.quarters(1)])
    }

    @Test("[SR-208e6b/AK-dg63] gives the same places at every resolution", arguments: [24, 96, 480, 960])
    func resolution(division: Int) throws {
        let file = MIDISketch(division: division, tracks: [[.note(38, at: division * 5 / 4)]])
        let score = try MIDIImporter(drumMap: .generalMIDI).score(from: file.bytes)

        #expect(abs(score.notes[0].position.sixteenths - 5) < 0.04)
    }

    @Test("[SR-f348f8/AK-k8jc] takes only the channel for drums if the file uses it")
    func drumChannel() throws {
        let score = try Self.score([.note(36, at: 0), .melodyNote(38, at: 0), .melodyNote(60, at: 480)])

        #expect(score.notes.map(\.instrument) == [.kick])
        #expect(score.source.partCount == 2)
        #expect(score.source.drumPartCount == 1)
    }

    @Test("[SR-f348f8/AK-v7zb] finds drums on another channel by their keys")
    func drumsByKeys() throws {
        let melody = (0..<8).map { step in MIDISketch.Event.melodyNote(UInt8(60 + step), at: step * 240) }
        let drums = (0..<4).map { step in
            MIDISketch.Event.melodyNote(step.isMultiple(of: 2) ? 36 : 38, at: step * 480)
        }
        let score = try Self.score(melody, drums)

        #expect(score.notes.map(\.instrument) == [.kick, .snare, .kick, .snare])
    }

    @Test("[SR-f348f8/AK-shk8] takes the part with the most notes if none looks like drums")
    func largestPart() throws {
        let long = (0..<8).map { step in MIDISketch.Event.melodyNote(UInt8(60 + step), at: step * 240) }
        let score = try Self.score([.melodyNote(72, at: 0)], long)

        #expect(score.notes.count == long.count)
    }

    @Test("[SR-1b0919/AK-jp0z] keeps the strongest of the same strokes")
    func repeatedStroke() throws {
        let score = try Self.score([
            .note(38, at: 0, velocity: 80), .note(38, at: 0, velocity: 110), .note(40, at: 0, velocity: 90)
        ])

        #expect(score.notes == [DrumNote(position: .zero, instrument: .snare, velocity: 110)])
    }

    @Test("[SR-1b0919/AK-k2xh] keeps strokes on other drums and at other places")
    func differentStrokes() throws {
        let score = try Self.score([.note(38, at: 0), .note(36, at: 0), .note(38, at: 1)])

        #expect(score.notes.map(\.instrument) == [.kick, .snare, .snare])
    }

    @Test("[SR-875804/AK-p7t2] uses the last tempo at a place")
    func lastTempo() throws {
        let score = try Self.score([.tempo(500_000, at: 0), .tempo(375_000, at: 0), .note(36, at: 0)])

        #expect(score.tempoMap.changes == [TempoChange(position: .zero, microsecondsPerQuarter: 375_000)])
    }

    @Test("[SR-875804/AK-wrj6] uses the last time signature at a place")
    func lastTimeSignature() throws {
        let score = try Self.score([
            .meter(3, power: 2, at: 0), .meter(1, power: 2, at: 0), .meter(6, power: 3, at: 0),
            .note(36, at: 0)
        ])

        #expect(score.meterChanges.map(\.timeSignature) == [TimeSignature(beats: 6, noteValue: 8)])
    }

    @Test("[SR-4760b5/AK-xsnx] starts with 120 quarter notes per minute")
    func assumedTempo() throws {
        let score = try Self.score([.note(36, at: 0), .tempo(400_000, at: 960)])

        #expect(score.tempoMap.beatsPerMinute(at: .zero) == 120)
        #expect(score.tempoMap.beatsPerMinute(at: Self.quarters(2)) == 150)
    }

    @Test("[SR-4760b5/AK-tc0b] starts in 4/4")
    func assumedTimeSignature() throws {
        let score = try Self.score([.note(36, at: 0), .meter(3, power: 2, at: 1_920)])

        #expect(score.meterChanges.map(\.timeSignature.beats) == [4, 3])
    }

    @Test(
        "[SR-c91598/AK-td4h] reads the keys of General MIDI",
        arguments: [
            (UInt8(36), DrumInstrument.kick), (37, .sideStick), (38, .snare), (42, .hiHatClosed),
            (44, .hiHatPedal),
            (46, .hiHatOpen), (49, .crashLeft), (51, .ride), (52, .china), (53, .rideBell), (55, .splash)
        ])
    func generalMIDI(key: UInt8, instrument: DrumInstrument) throws {
        #expect(try Self.score([.note(key, at: 0)]).notes.map(\.instrument) == [instrument])
    }

    @Test("[SR-c91598/AK-dt43] reads a key as the drummer wants")
    func changedKey() throws {
        let map = DrumMap.generalMIDI.assigning(.china, toKey: 60)
        let score = try MIDIImporter(drumMap: map).score(from: MIDISketch(tracks: [[.note(60, at: 0)]]).bytes)

        #expect(score.notes.map(\.instrument) == [.china])
        #expect(score.source.unknownKeys.isEmpty)
    }

    @Test("[SR-c91598/AK-yj6z] keeps the strokes of a key without an instrument")
    func unknownKey() throws {
        let score = try Self.score([.note(36, at: 0), .note(60, at: 0), .note(60, at: 480)])

        #expect(score.notes.map(\.instrument) == [.kick, .other, .other])
        #expect(score.source.keys == [36: 1, 60: 2])
        #expect(score.source.unknownKeys == [60: 2])
    }
}
