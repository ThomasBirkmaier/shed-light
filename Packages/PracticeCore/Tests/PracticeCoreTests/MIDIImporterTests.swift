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

    /// Returns a part on the first channel with a stroke on each of the given keys, one after the other.
    private static func part(_ keys: [UInt8]) -> [MIDISketch.Event] {
        keys.enumerated().map { index, key in .melodyNote(key, at: index * 240) }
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

    @Test("[SR-f348f8/AK-ryvg] leaves out a melody on the keys of the drums beside a whole drum kit")
    func melodyBesideKit() throws {
        let kit = Self.part([36, 42, 38, 42])
        let bass = Self.part([36, 43, 45, 41, 47])
        let guitar = Self.part([40, 47, 52, 45, 57])
        let score = try Self.score(bass, kit, guitar)

        #expect(try score.notes == Self.score(kit).notes)
        #expect(score.source.drumPartCount == 1)
        #expect(score.source.partCount == 3)
    }

    @Test("[SR-f348f8/AK-ryvg] keeps the cymbals that have a part of their own beside a drum kit")
    func cymbalsBesideKit() throws {
        let kit = Self.part([36, 42, 38, 42])
        let cymbals = Self.part([49, 51, 57])

        #expect(try Self.score(kit, cymbals).notes.count == kit.count + cymbals.count)
    }

    @Test("[SR-f348f8/AK-zf68] joins the drums that have a part each")
    func partForEachDrum() throws {
        let toms = Self.part([50, 47, 43])
        let parts = [Self.part([36]), Self.part([38]), Self.part([42]), toms, Self.part([52])]
        let melody = Self.part([60, 62, 64])
        let score = try MIDIImporter(drumMap: .generalMIDI)
            .score(from: MIDISketch(format: 1, tracks: parts + [melody]).bytes)

        #expect(score.notes.count == parts.joined().count)
        #expect(score.source.drumPartCount == parts.count)
    }

    @Test(
        "[SR-f348f8/AK-pqc1] takes a single part of drums as it is, with or without the channel for drums",
        arguments: [[36, 42, 38, 42], [36, 38, 43], [36, 49, 60, 38, 36, 38, 36, 38, 36, 38, 36]] as [[UInt8]]
    )
    func singlePart(keys: [UInt8]) throws {
        let drums = Self.part(keys)
        let onDrumChannel = drums.map { event in
            MIDISketch.Event(tick: event.tick, bytes: [0x99] + event.bytes.dropFirst())
        }
        let bass = Self.part([41, 43, 45, 47])
        let score = try Self.score(onDrumChannel, bass)

        #expect(score.notes.count == keys.count)
        #expect(try Self.score(drums).notes == score.notes)
        #expect(try Self.score(drums, bass).notes == score.notes)
    }

    @Test("[SR-f348f8/AK-shk8] takes the part with the most notes if none looks like drums")
    func largestPart() throws {
        let long = (0..<8).map { step in MIDISketch.Event.melodyNote(UInt8(60 + step), at: step * 240) }
        let score = try Self.score([.melodyNote(72, at: 0)], long)

        #expect(score.notes.count == long.count)
    }

    @Test(
        "[SR-f0ccb0/AK-bnqz] reads the names of markers in the encodings that music programs use",
        arguments: [
            ([0xC3, 0x9C, 0x62, 0x65, 0x72], "Über"), ([0xDC, 0x62, 0x65, 0x72], "Über"),
            ([0x86, 0x62, 0x65, 0x72], "Über"), ([0x52, 0x65, 0x66, 0x72, 0xE3, 0x6F], "Refrão"),
            ([0x80, 0xFF, 0x41], "ÄˇA"), ([0x50, 0x72, 0xE9], "Pré"), ([0x50, 0x72, 0x8E], "Pré"),
            ([0x44, 0x6F, 0x6E, 0xD5, 0x74], "Don’t"), ([0xD2, 0x41, 0xD3], "“A”"),
            ([0xFE, 0xFF, 0x00, 0x41, 0x00, 0xDC], "AÜ"), ([0xFF, 0xFE, 0x41, 0x00, 0xDC, 0x00], "AÜ")
        ] as [([UInt8], String)]
    )
    func markerName(bytes: [UInt8], name: String) throws {
        let marker = MIDISketch.Event(tick: 0, bytes: [0xFF, 0x06, UInt8(bytes.count)] + bytes)
        let names = try Self.score([marker, .note(36, at: 0)]).markers.map(\.name)

        #expect(names == [name])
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

    @Test("[SR-208e6b/AK-p2k5] keeps the time over every kind of message and a longer header")
    func rareContent() throws {
        let file = MIDISketch(tracks: [
            [
                // The pressure of a hand on all keys has one byte of data, the others have two.
                MIDISketch.Event(tick: 100, bytes: [0xD9, 64]),
                MIDISketch.Event(tick: 200, bytes: [0xA9, 38, 64]),
                MIDISketch.Event(tick: 300, bytes: [0xE9, 0, 64]),
                MIDISketch.Event(tick: 400, bytes: [0xF7, 2, 1, 2]),
                .note(36, at: 480)
            ]
        ])
        let header = file.bytes.prefix(14)
        let longer = header.prefix(4) + [0, 0, 0, 8] + header.dropFirst(8) + [0, 0] + file.bytes.dropFirst(14)
        for bytes in [file.bytes, Array(longer)] {
            let score = try MIDIImporter(drumMap: .generalMIDI).score(from: bytes)
            #expect(score.notes.map(\.position) == [Self.quarters(1)])
        }
    }

    @Test("[SR-f348f8/AK-shk8] takes no melody for drums because its lowest notes are keys of drums")
    func lowMelody() throws {
        let low: [UInt8] = [36, 38, 40, 41, 43, 64, 65, 67]
        let score = try Self.score(Self.part(low), Self.part(Array(60..<76)))

        #expect(score.notes.count == 16)
    }

    @Test("[SR-f0ccb0/AK-dpkg] reads the name that a program gives to every marker as none")
    func unnamedMarker() throws {
        let score = try Self.score([
            .marker("Marker ##", at: 0), .marker(" Verse \0", at: 960), .note(36, at: 1_920)
        ])

        #expect(score.markers.map(\.name) == ["", "Verse"])
    }
}
