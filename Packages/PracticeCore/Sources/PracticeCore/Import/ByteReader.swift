/// Reads the bytes of a MIDI file in order and refuses to read past their end.
struct ByteReader {
    private static let bitsPerByte: Int = 8

    private static let bitsPerLengthByte: Int = 7

    private static let maximumLengthBytes: Int = 4

    /// The byte that comes next, counted from the start of the file.
    private(set) var offset: Int

    /// The first byte that the reader must not read.
    let end: Int

    private let bytes: [UInt8]

    /// Tells whether every byte is read.
    var isAtEnd: Bool { offset >= end }

    /// The number of bytes that are left.
    var remaining: Int { end - offset }

    /// Creates a reader for all given bytes.
    init(_ bytes: [UInt8]) {
        self.init(bytes: bytes, offset: 0, end: bytes.count)
    }

    private init(bytes: [UInt8], offset: Int, end: Int) {
        self.bytes = bytes
        self.offset = offset
        self.end = end
    }

    /// Returns the next byte without moving on.
    func peek() throws(MIDIImportError) -> UInt8 {
        guard !isAtEnd else {
            throw .truncated
        }
        return bytes[offset]
    }

    /// Reads the next byte.
    mutating func byte() throws(MIDIImportError) -> UInt8 {
        let value: UInt8 = try peek()
        offset += 1
        return value
    }

    /// Reads a byte of an event, which must stay below 128.
    mutating func dataByte() throws(MIDIImportError) -> UInt8 {
        let start: Int = offset
        let value: UInt8 = try byte()
        guard value <= UInt8(Int8.max) else {
            throw .damaged(byte: start)
        }
        return value
    }

    /// Reads a whole number that takes the given number of bytes, the largest part first.
    mutating func integer(byteCount: Int) throws(MIDIImportError) -> Int {
        var value: Int = 0
        for _: Int in 0..<byteCount {
            value = value << Self.bitsPerByte | Int(try byte())
        }
        return value
    }

    /// Reads a length, which takes one to four bytes.
    mutating func length() throws(MIDIImportError) -> Int {
        let start: Int = offset
        var value: Int = 0
        for _: Int in 0..<Self.maximumLengthBytes {
            let part: UInt8 = try byte()
            value = value << Self.bitsPerLengthByte | Int(part & UInt8(Int8.max))
            if part <= UInt8(Int8.max) {
                return value
            }
        }
        throw .damaged(byte: start)
    }

    /// Reads the given number of bytes.
    mutating func bytes(count: Int) throws(MIDIImportError) -> [UInt8] {
        let part: Self = try part(count: count)
        return Array(bytes[part.offset..<part.end])
    }

    /// Moves past the given number of bytes and returns a reader for them.
    mutating func part(count: Int) throws(MIDIImportError) -> Self {
        guard count <= remaining else {
            throw .truncated
        }
        let part: Self = .init(bytes: bytes, offset: offset, end: offset + count)
        offset = part.end
        return part
    }
}
