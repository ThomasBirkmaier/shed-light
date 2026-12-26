/// Finds out which recordings of a song hold the band and which hold the drums.
///
/// What the app heard counts first, then the name of the file. Of two other files, the first one holds the band.
/// Next to "Song without drums", a file that is called only "Song" holds everything and has no place.
public struct RecordingPair: Sendable {
    /// The recording of the band, or nothing if there is none.
    public let band: ImportFile?
    /// The recording of the drums, or nothing if there is none.
    public let drums: ImportFile?

    /// Sorts recordings of one song, of which the last one for a part counts.
    public init(_ recordings: [ImportFile]) {
        let open: [ImportFile] = recordings.filter { file in file.part == nil }
        let namedBand: ImportFile? = Self.best(of: recordings, for: .band)
        let namedDrums: ImportFile? = Self.best(of: recordings, for: .drums)
        let hasTwoNames: Bool = Set(open.map { file in PartName(file.name).song }).count > 1
        guard namedBand == nil, namedDrums == nil, hasTwoNames else {
            let bandSong: String? = namedBand.map { file in PartName(file.name).song }
            let others: [ImportFile] = open.filter { file in PartName(file.name).song != bandSong }
            band = namedBand ?? open.last
            drums = namedDrums ?? (namedBand == nil ? nil : others.last)
            return
        }
        let last: ImportFile? = open.last { file in PartName(file.name).startsWithDrums } ?? open.last
        band = open.first { file in file != last }
        drums = last
    }

    /// Returns the last file that holds a part.
    private static func best(of files: [ImportFile], for part: RecordingPart) -> ImportFile? {
        let fitting: [ImportFile] = files.filter { file in file.part == part }
        // The song without its drums leaves more to the drummer than the one with them.
        return fitting.last { file in file.content != .everything } ?? fitting.last
    }

    /// Tells whether a recording has a place in the song.
    public func contains(_ file: ImportFile) -> Bool { file == band || file == drums }
}
