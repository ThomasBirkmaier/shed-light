/// Finds out which recordings of a song hold the band and which hold the drums.
///
/// The choice of the drummer counts first, then the name of the file. Of two other files, the first one holds the band.
nonisolated struct RecordingPair {
    /// The recording of the band, or nothing if there is none.
    let band: ImportFile?
    /// The recording of the drums, or nothing if there is none.
    let drums: ImportFile?

    /// Sorts recordings of one song, of which the last one for a part counts.
    init(_ recordings: [ImportFile]) {
        let open: [ImportFile] = recordings.filter { file in file.part == nil }
        let namedBand: ImportFile? = recordings.last { file in file.part == .band }
        let namedDrums: ImportFile? = recordings.last { file in file.part == .drums }
        let hasTwoNames: Bool = Set(open.map { file in PartName(file.name).song }).count > 1
        let isUndecided: Bool = namedBand == nil && namedDrums == nil && hasTwoNames
        band = namedBand ?? (isUndecided ? open.first : open.last)
        drums = namedDrums ?? (namedBand != nil || isUndecided ? open.last : nil)
    }

    /// Tells whether a recording has a place in the song.
    func contains(_ file: ImportFile) -> Bool { file == band || file == drums }
}
