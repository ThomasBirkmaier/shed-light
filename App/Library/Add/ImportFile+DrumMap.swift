import Foundation
import PracticeCore
import SongFolder

extension ImportFile {
    /// Reads the file as a drum map of Addictive Drums 2.
    ///
    /// - Returns: The drum of each key.
    /// - Throws: `DrumMapError` if the file holds something else, or the error of the system.
    func drumMap() throws -> DrumMap {
        guard let map: DrumMap = DrumMapFile.drumMap(from: Array(try Data(contentsOf: url))) else {
            throw DrumMapError.unreadable(name)
        }
        return map
    }
}
