import SongFolder

extension ImportFile {
    /// Tells whether one song has room for only one of two files, whatever their names are.
    func isForSamePart(as other: Self) -> Bool {
        guard kind == .audio else {
            return kind == other.kind
        }
        // A recording whose name says nothing holds the song.
        return kind == other.kind && (part ?? .band) == (other.part ?? .band)
    }
}
