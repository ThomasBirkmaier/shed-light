extension FolderMemory: Codable {
    /// The names under which the memory is stored.
    private enum CodingKeys: String, CodingKey {
        case files
        case version
    }

    /// A file with what the library took from it.
    private struct StoredFile: Codable {
        /// The path below the folder of the app.
        let path: String
        /// What the library took.
        let entry: Entry
    }

    /// The version of the stored form.
    private static let version: Int = 1

    /// Reads a stored memory.
    ///
    /// - Throws: `FolderMemoryError` if a newer version of the app wrote it, or the error of the decoder.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        let found: Int = try container.decode(Int.self, forKey: .version)
        guard found <= Self.version else {
            throw FolderMemoryError.newerVersion(found)
        }
        var stored: [FilePlace: Entry] = [:]
        for file: StoredFile in try container.decode([StoredFile].self, forKey: .files) {
            guard let place: FilePlace = .init(path: file.path) else {
                throw DecodingError.dataCorruptedError(
                    forKey: .files,
                    in: container,
                    debugDescription: "A file has no name."
                )
            }
            stored[place] = file.entry
        }
        self.init(entries: stored)
    }

    /// Stores the memory with its version, the files in the order of their paths.
    public func encode(to encoder: any Encoder) throws {
        var container: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
        let files: [StoredFile] = entries.sorted { first, second in
            FilePlace.areInOrder(first.key, second.key)
        }
        .map { place, entry in StoredFile(path: place.path, entry: entry) }
        try container.encode(Self.version, forKey: .version)
        try container.encode(files, forKey: .files)
    }
}
