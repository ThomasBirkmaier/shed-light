import Foundation
import SongFolder
import UniformTypeIdentifiers

extension ImportFile.Kind {
    /// The extension of the drum maps of Addictive Drums 2.
    nonisolated static let drumMapExtension: String = "ad2map"

    /// Finds out what the app can do with a file, or returns nothing if the app cannot use it.
    nonisolated init?(_ file: URL) {
        let fileExtension: String = file.pathExtension.lowercased()
        let type: UTType? = .init(filenameExtension: fileExtension)
        if fileExtension == Self.drumMapExtension {
            self = .drumMap
        } else if type?.conforms(to: .midi) == true {
            self = .midi
        } else if type?.conforms(to: .audio) == true {
            self = .audio
        } else {
            return nil
        }
    }
}
