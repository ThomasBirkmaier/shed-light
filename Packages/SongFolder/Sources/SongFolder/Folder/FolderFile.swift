/// A file in the folder of the app as the iPhone knows it at one moment.
public struct FolderFile: Hashable, Codable, Sendable {
    /// Where the file is.
    public let place: FilePlace
    /// What the app can do with the file.
    public let kind: ImportFile.Kind
    /// The newest version that the iPhone knows of.
    public let version: FileVersion
    /// Tells whether this version is on the iPhone with all of its content.
    public let isHere: Bool

    /// Describes a file.
    ///
    /// - Parameters:
    ///   - place: Where the file is.
    ///   - kind: What the app can do with the file.
    ///   - version: The newest version that the iPhone knows of.
    ///   - isHere: Tells whether this version is on the iPhone with all of its content.
    public init(place: FilePlace, kind: ImportFile.Kind, version: FileVersion, isHere: Bool) {
        self.place = place
        self.kind = kind
        self.version = version
        self.isHere = isHere
    }
}
