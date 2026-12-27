import AVFAudio
import AudioToolbox

/// Reads an audio file piece by piece in the format that the app asks for.
///
/// Safe, because only the reader itself uses the pointer to the open file, and only as long as the file is open.
@safe
nonisolated final class AudioFileReader {
    /// The number of frames that are read at once.
    private static let pieceLength: AVAudioFrameCount = 65_536

    /// The open file.
    private let file: ExtAudioFileRef

    /// Opens a file.
    ///
    /// - Parameters:
    ///   - url: The place of the file.
    ///   - format: The format that the pieces get, whatever the file has.
    /// - Throws: `SoundError.unreadableRecording` if the system cannot read the file.
    init(_ url: URL, format: AVAudioFormat) throws {
        var opened: ExtAudioFileRef?
        try unsafe Self.check(ExtAudioFileOpenURL(url as CFURL, &opened))
        guard let source: ExtAudioFileRef = unsafe opened else {
            throw SoundError.emptyRecording
        }
        unsafe file = source
        let size: UInt32 = .init(MemoryLayout<AudioStreamBasicDescription>.size)
        let property: ExtAudioFilePropertyID = kExtAudioFileProperty_ClientDataFormat
        try unsafe Self.check(ExtAudioFileSetProperty(source, property, size, format.streamDescription))
    }

    /// Reads a file in any format that the iPhone can play, piece by piece at the sample rate of the engine.
    ///
    /// - Parameters:
    ///   - file: The place of the file.
    ///   - use: Takes the samples of a piece for the left and for the right ear; its error ends the reading.
    /// - Throws: `SoundError.unreadableRecording` if the system cannot read the file, or the error of the use.
    static func readPieces(of file: URL, use: ([Float], [Float]) throws -> Void) throws {
        let piece: AVAudioPCMBuffer = try makePiece()
        let reader: Self = try .init(file, format: piece.format)
        while try reader.read(into: piece), let sides = unsafe piece.floatChannelData {
            let count: Int = .init(piece.frameLength)
            try use(
                unsafe Array(UnsafeBufferPointer(start: sides[0], count: count)),
                unsafe Array(UnsafeBufferPointer(start: sides[1], count: count))
            )
        }
    }

    /// Reads only the start of a file, to find out whether the app can play it.
    ///
    /// - Parameter file: The place of the file.
    /// - Throws: `SoundError.emptyRecording` if the file holds no sound, or `SoundError.unreadableRecording`.
    @concurrent
    static func check(_ file: URL) async throws {
        let piece: AVAudioPCMBuffer = try makePiece()
        guard try Self(file, format: piece.format).read(into: piece) else {
            throw SoundError.emptyRecording
        }
    }

    /// Returns room for the next frames of a file.
    private static func makePiece() throws -> AVAudioPCMBuffer {
        guard
            let format: AVAudioFormat = .stereo,
            let piece: AVAudioPCMBuffer = .init(pcmFormat: format, frameCapacity: pieceLength)
        else {
            throw SoundError.noOutput
        }
        return piece
    }

    /// Throws an error if a status of the system tells of one.
    private static func check(_ status: OSStatus) throws {
        guard status == noErr else {
            throw SoundError.unreadableRecording(status)
        }
    }

    /// Reads the next frames and tells whether there were any.
    func read(into piece: AVAudioPCMBuffer) throws -> Bool {
        var count: UInt32 = piece.frameCapacity
        piece.frameLength = piece.frameCapacity
        try unsafe Self.check(ExtAudioFileRead(file, &count, piece.mutableAudioBufferList))
        piece.frameLength = count
        return count > 0
    }

    deinit {
        unsafe ExtAudioFileDispose(file)
    }
}
