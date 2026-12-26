private import Foundation

/// The events of a MIDI file that matter for a song, collected from all tracks.
struct MIDIEvents {
    /// The first bytes of the events, without the channel.
    private enum Status {
        static let noteOn: UInt8 = 0x90
        static let program: UInt8 = 0xC0
        static let channelPressure: UInt8 = 0xD0
        static let systemExclusive: UInt8 = 0xF0
        static let systemExclusiveEnd: UInt8 = 0xF7
        static let meta: UInt8 = 0xFF
        static let first: UInt8 = 0x80
        static let channelBits: UInt8 = 0x0F
    }

    /// The kinds of meta events.
    private enum Meta {
        static let marker: UInt8 = 0x06
        static let endOfTrack: UInt8 = 0x2F
        static let tempo: UInt8 = 0x51
        static let timeSignature: UInt8 = 0x58
        static let tempoLength: Int = 3
        static let timeSignatureLength: Int = 2
        static let largestNoteValueExponent: UInt8 = 6
    }

    /// The text that Logic writes for a marker without a name.
    private static let unnamedMarker: String = "Marker ##"

    /// The notes in the order of the file.
    private(set) var strokes: [MIDIStroke] = []

    /// The tempo changes in the order of the file.
    private(set) var tempoChanges: [TempoChange] = []

    /// The time signatures in the order of the file.
    private(set) var meterChanges: [MeterChange] = []

    /// The markers in the order of the file.
    private(set) var markers: [Marker] = []

    /// Returns the name of a marker: UTF-8, or else the older encoding of the Mac.
    ///
    /// A marker that nobody named has an empty name.
    private static func text(of bytes: [UInt8]) -> String {
        let text: String =
            String(bytes: bytes, encoding: .utf8) ?? String(bytes: bytes, encoding: .macOSRoman) ?? ""
        let name: String = text.trimmingCharacters(in: .whitespacesAndNewlines.union(.controlCharacters))
        return name == Self.unnamedMarker ? "" : name
    }

    /// Returns the place that a number of file ticks stands for.
    private static func position(
        fileTicks: Int,
        division: Int
    ) throws(MIDIImportError) -> Position {
        guard fileTicks <= Position.maximumQuarters * division else {
            throw .tooLong
        }
        return Position(ticks: (fileTicks * Position.ticksPerQuarter).nearestQuotient(dividedBy: division))
    }

    /// Reads all events of a track.
    mutating func read(
        _ reader: inout ByteReader,
        track: Int,
        division: Int
    ) throws(MIDIImportError) {
        var fileTicks: Int = 0
        var status: UInt8 = 0
        while !reader.isAtEnd {
            fileTicks += try reader.length()
            let position: Position = try Self.position(fileTicks: fileTicks, division: division)
            let start: Int = reader.offset
            let next: UInt8 = try reader.peek()
            switch next {
            case Status.meta:
                if try readMeta(&reader, at: position) == Meta.endOfTrack {
                    return
                }

            case Status.systemExclusive, Status.systemExclusiveEnd:
                _ = try reader.byte()
                _ = try reader.part(count: try reader.length())

            case Status.first..<Status.systemExclusive:
                status = try reader.byte()
                try readChannelEvent(&reader, status: status, at: position, track: track)

            case ..<Status.first where status >= Status.first:
                try readChannelEvent(&reader, status: status, at: position, track: track)

            default:
                throw .damaged(byte: start)
            }
        }
    }

    /// Reads the rest of a channel event and keeps it if it is a stroke.
    private mutating func readChannelEvent(
        _ reader: inout ByteReader,
        status: UInt8,
        at position: Position,
        track: Int
    ) throws(MIDIImportError) {
        let channel: UInt8 = status & Status.channelBits
        let kind: UInt8 = status & ~Status.channelBits
        let key: UInt8 = try reader.dataByte()
        guard kind != Status.program, kind != Status.channelPressure else {
            return
        }
        let velocity: UInt8 = try reader.dataByte()
        // A note with the strength 0 is the end of a note.
        guard kind == Status.noteOn, velocity > 0 else {
            return
        }
        let part: MIDIPart = .init(track: track, channel: channel)
        strokes.append(MIDIStroke(position: position, part: part, key: key, velocity: velocity))
    }

    /// Reads a meta event, keeps it if a song needs it, and returns its kind.
    private mutating func readMeta(
        _ reader: inout ByteReader,
        at position: Position
    ) throws(MIDIImportError) -> UInt8 {
        _ = try reader.byte()
        let start: Int = reader.offset
        let kind: UInt8 = try reader.byte()
        var content: ByteReader = try reader.part(count: try reader.length())
        switch kind {
        case Meta.marker:
            let name: String = Self.text(of: try content.bytes(count: content.remaining))
            markers.append(Marker(position: position, name: name))

        case Meta.tempo:
            guard content.remaining == Meta.tempoLength else {
                throw .damaged(byte: start)
            }
            let length: Int = try content.integer(byteCount: Meta.tempoLength)
            guard TempoChange.supportedMicrosecondsPerQuarter.contains(length) else {
                throw .unusableTempo(position)
            }
            tempoChanges.append(TempoChange(position: position, microsecondsPerQuarter: length))

        case Meta.timeSignature:
            guard content.remaining >= Meta.timeSignatureLength else {
                throw .damaged(byte: start)
            }
            let beats: UInt8 = try content.byte()
            let exponent: UInt8 = min(try content.byte(), Meta.largestNoteValueExponent + 1)
            guard let signature: TimeSignature = .init(beats: Int(beats), noteValue: 1 << Int(exponent))
            else {
                throw .unusableTimeSignature(position)
            }
            meterChanges.append(MeterChange(position: position, timeSignature: signature))

        default:
            break
        }
        return kind
    }
}
