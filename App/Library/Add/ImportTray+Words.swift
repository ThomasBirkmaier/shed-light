import SongFolder

/// What the app says about files that are in no song.
extension ImportTray {
    /// Tells what the drummer can do with a recording that is in no song.
    func advice(for leftover: ImportFile) -> String {
        let name: String = leftover.name.shownFileName
        guard drafts.contains(where: { draft in recordings(for: draft).contains(leftover) }) else {
            return "“\(name)” has no MIDI file yet. Please add the one that belongs to it."
        }
        return replacedSong == nil
            ? "“\(name)” is not used. Choose it in a song above, or add its MIDI file."
            : "“\(name)” is not used. You can choose it above."
    }
}
