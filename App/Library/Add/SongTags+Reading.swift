import AVFoundation

nonisolated extension SongTags {
    /// The names under which files store an artist, the best one first.
    ///
    /// That of the album comes first, because the one of a song often names its guests, too.
    /// Such a song would otherwise stand apart from the others of its band.
    private static let artistIdentifiers: [AVMetadataIdentifier] = [
        .id3MetadataBand, .iTunesMetadataAlbumArtist, .commonIdentifierArtist
    ]
    /// The names under which files store the place of a song in its album.
    private static let trackIdentifiers: [AVMetadataIdentifier] = [
        .id3MetadataTrackNumber, .iTunesMetadataTrackNumber
    ]

    /// Reads the tags of a recording; a file without them, or with damaged ones, says nothing.
    @concurrent
    static func read(from file: URL) async -> Self {
        guard let items: [AVMetadataItem] = try? await AVURLAsset(url: file).load(.metadata) else {
            return Self()
        }
        var tags: Self = .init()
        tags.title = await text(of: .commonIdentifierTitle, in: items)
        tags.album = await text(of: .commonIdentifierAlbumName, in: items)
        for identifier: AVMetadataIdentifier in artistIdentifiers where tags.artist == nil {
            tags.artist = await text(of: identifier, in: items)
        }
        for identifier: AVMetadataIdentifier in trackIdentifiers where tags.track == nil {
            tags.track = await number(of: identifier, in: items)
        }
        return tags
    }

    /// Reads a text, or returns nothing if the file has none or only blanks.
    private static func text(
        of identifier: AVMetadataIdentifier,
        in items: [AVMetadataItem]
    ) async -> String? {
        let found: [AVMetadataItem] = AVMetadataItem.metadataItems(
            from: items,
            filteredByIdentifier: identifier
        )
        guard let item: AVMetadataItem = found.first, let text: String = try? await item.load(.stringValue)
        else {
            return nil
        }
        let words: String = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return words.isEmpty ? nil : words
    }

    /// Reads a number that can stand before the number of all, as in "1/6" or in the data of an M4A file.
    private static func number(
        of identifier: AVMetadataIdentifier,
        in items: [AVMetadataItem]
    ) async -> Int? {
        let text: String? = await text(of: identifier, in: items)
        if let number: Int = text?.split(separator: "/").first.flatMap({ part in Int(part) }) {
            return number
        }
        let found: [AVMetadataItem] = AVMetadataItem.metadataItems(
            from: items,
            filteredByIdentifier: identifier
        )
        guard let item: AVMetadataItem = found.first else {
            return nil
        }
        if let number: Int = (try? await item.load(.numberValue))?.intValue {
            return number
        }
        return (try? await item.load(.dataValue)).flatMap(track(in:))
    }
}
