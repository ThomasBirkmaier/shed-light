import Testing

@testable import PracticeCore

/// Checks that the import names the reason when a file cannot become a song.
@Suite
struct MIDIRefusalTests {
    /// A stroke, so that a file has something to refuse besides its silence.
    private static let stroke = MIDISketch.Event.note(36, at: 0)

    /// Returns the reason why the import refuses the bytes, or nothing if it takes them.
    private static func refusal(of bytes: [UInt8]) -> MIDIImportError? {
        do {
            _ = try MIDIImporter(drumMap: .generalMIDI).score(from: bytes)
            return nil
        } catch {
            return error
        }
    }

    @Test("[SR-00d84c/AK-kn1v] refuses what is no MIDI file", arguments: ["", "MT", "RIFF and more"])
    func otherFile(text: String) {
        #expect(Self.refusal(of: Array(text.utf8)) == .notMIDI)
    }

    @Test("[SR-00d84c/AK-ns57] refuses a file that ends too early")
    func cutFile() {
        let bytes = MIDISketch(tracks: [[Self.stroke, .marker("End", at: 480)]]).bytes

        for count in 4..<bytes.count {
            #expect(Self.refusal(of: Array(bytes.prefix(count))) == .truncated)
        }
    }

    @Test("[SR-00d84c/AK-yqrp] refuses a file that breaks the rules of the format")
    func damagedFile() {
        let withoutStatus = MIDISketch(tracks: [[MIDISketch.Event(tick: 0, bytes: [38, 90])]])
        let withShortTempo = MIDISketch(tracks: [[MIDISketch.Event(tick: 0, bytes: [0xFF, 0x51, 1, 7])]])
        let withHighKey = MIDISketch(tracks: [[MIDISketch.Event(tick: 0, bytes: [0x99, 0x80, 90])]])

        #expect(Self.refusal(of: withoutStatus.bytes) == .damaged(byte: 23))
        #expect(Self.refusal(of: withShortTempo.bytes) == .damaged(byte: 24))
        #expect(Self.refusal(of: withHighKey.bytes) == .damaged(byte: 24))
        #expect(
            Self.refusal(of: MIDISketch(division: 0, tracks: [[Self.stroke]]).bytes) == .damaged(byte: 12))
    }

    @Test("[SR-00d84c/AK-k9hf] refuses a file of independent patterns")
    func independentPatterns() {
        #expect(
            Self.refusal(of: MIDISketch(format: 2, tracks: [[Self.stroke]]).bytes) == .unsupportedFormat(2))
    }

    @Test("[SR-00d84c/AK-httt] refuses a file that counts in frames of a video")
    func videoFrames() {
        #expect(
            Self.refusal(of: MIDISketch(division: 0xE728, tracks: [[Self.stroke]]).bytes)
                == .unsupportedTimeBase)
    }

    @Test("[SR-00d84c/AK-b3v6] refuses a file without a stroke")
    func silentFile() {
        #expect(Self.refusal(of: MIDISketch(tracks: [[.tempo(500_000, at: 0)]]).bytes) == .noNotes)
    }

    @Test("[SR-00d84c/AK-z1fc] refuses a file with more than 20,000 quarter notes")
    func longFile() {
        #expect(Self.refusal(of: MIDISketch(division: 1, tracks: [[.note(36, at: 20_000)]]).bytes) == nil)
        #expect(
            Self.refusal(of: MIDISketch(division: 1, tracks: [[.note(36, at: 20_001)]]).bytes) == .tooLong)
    }

    @Test("[SR-00d84c/AK-fgw7] refuses a tempo outside 4 to 1,000 quarter notes per minute")
    func unusableTempo() {
        func refusal(_ microseconds: Int) -> MIDIImportError? {
            Self.refusal(of: MIDISketch(tracks: [[Self.stroke, .tempo(microseconds, at: 480)]]).bytes)
        }
        let place = Position(ticks: Position.ticksPerQuarter)

        #expect(refusal(15_000_000) == nil)
        #expect(refusal(60_000) == nil)
        #expect(refusal(15_000_001) == .unusableTempo(place))
        #expect(refusal(59_999) == .unusableTempo(place))
    }

    @Test("[SR-00d84c/AK-gmc1] refuses a time signature that no bar can have")
    func unusableTimeSignature() {
        func refusal(beats: UInt8, power: UInt8) -> MIDIImportError? {
            Self.refusal(of: MIDISketch(tracks: [[.meter(beats, power: power, at: 0), Self.stroke]]).bytes)
        }

        #expect(refusal(beats: 99, power: 6) == nil)
        #expect(refusal(beats: 0, power: 2) == .unusableTimeSignature(.zero))
        #expect(refusal(beats: 100, power: 2) == .unusableTimeSignature(.zero))
        #expect(refusal(beats: 4, power: 7) == .unusableTimeSignature(.zero))
        #expect(refusal(beats: 4, power: 255) == .unusableTimeSignature(.zero))
    }
}
