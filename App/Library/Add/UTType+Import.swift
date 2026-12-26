import SongFolder
import UniformTypeIdentifiers

extension UTType {
    /// The drum maps of Addictive Drums 2.
    static let drumMaps: [UTType] =
        [UTType(filenameExtension: ImportFile.Kind.drumMapExtension)].compactMap(\.self)

    /// The files of a song.
    static let songFiles: [UTType] = [.midi, .audio]
}
