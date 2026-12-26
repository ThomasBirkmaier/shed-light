/// The content of a MIDI file, with every place in ticks of a position.
struct MIDIFile {
    private static let headerName: [UInt8] = Array("MThd".utf8)

    private static let trackName: [UInt8] = Array("MTrk".utf8)

    private static let chunkNameLength: Int = 4

    private static let chunkLengthBytes: Int = 4

    private static let headerLength: Int = 6

    private static let numberBytes: Int = 2

    private static let videoTimeBase: Int = 0x8000

    private static let independentPatterns: Int = 2

    /// Everything that the tracks hold.
    let events: MIDIEvents

    /// Reads the bytes of a file.
    init(_ bytes: [UInt8]) throws(MIDIImportError) {
        var reader: ByteReader = .init(bytes)
        guard bytes.starts(with: Self.headerName) else {
            throw .notMIDI
        }
        _ = try reader.bytes(count: Self.chunkNameLength)
        let announcedLength: Int = try reader.integer(byteCount: Self.chunkLengthBytes)
        guard announcedLength >= Self.headerLength else {
            throw .damaged(byte: Self.chunkNameLength)
        }
        var header: ByteReader = try reader.part(count: announcedLength)
        let format: Int = try header.integer(byteCount: Self.numberBytes)
        guard format < Self.independentPatterns else {
            throw .unsupportedFormat(format)
        }
        let trackCount: Int = try header.integer(byteCount: Self.numberBytes)
        let divisionOffset: Int = header.offset
        let division: Int = try header.integer(byteCount: Self.numberBytes)
        guard division < Self.videoTimeBase else {
            throw .unsupportedTimeBase
        }
        guard division > 0 else {
            throw .damaged(byte: divisionOffset)
        }
        events = try Self.events(of: &reader, trackCount: trackCount, division: division)
    }

    /// Reads all tracks and skips chunks of other kinds.
    private static func events(
        of reader: inout ByteReader,
        trackCount: Int,
        division: Int
    ) throws(MIDIImportError) -> MIDIEvents {
        var collected: MIDIEvents = .init()
        var track: Int = 0
        while track < trackCount {
            let name: [UInt8] = try reader.bytes(count: chunkNameLength)
            let length: Int = try reader.integer(byteCount: chunkLengthBytes)
            var chunk: ByteReader = try reader.part(count: length)
            if name == trackName {
                try collected.read(&chunk, track: track, division: division)
                track += 1
            }
        }
        return collected
    }
}
