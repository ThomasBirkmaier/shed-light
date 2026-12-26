import SongFolder
import UniformTypeIdentifiers

extension SongPart {
    /// The files that can be this part.
    var type: UTType { self == .score ? .midi : .audio }
}
