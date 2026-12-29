import Foundation
import SongFolder

/// Finds files that the drummer did not choose for a song, but that have its name.
extension ChosenSong {
    /// The names of the song: those of its new files, and the one that it has in the library.
    private var names: [String] {
        // The library calls the MIDI file of each song the same.
        let newScore: URL? = score == earlier?.files?.midi ? nil : score
        let places: [URL] = [recordings[.band], recordings[.drums], newScore].compactMap(\.self)
        return places.map { file in file.deletingPathExtension().lastPathComponent }
            + [earlier?.name].compactMap(\.self)
    }

    /// Returns the song with a new MIDI file that has its name in the library, unless the drummer chose one.
    ///
    /// - Parameters:
    ///   - files: All files.
    ///   - others: All songs that the drummer has put together, which keep their MIDI files.
    /// - Returns: The song.
    func takingScore(from files: [ImportFile], besides others: [Self]) -> Self {
        guard let earlier: EarlierVersion, score == earlier.files?.midi else {
            return self
        }
        let new: ImportFile? = files.last { file in
            file.kind == .midi && file.album == album && PartName.areOfSameSong(earlier.name, file.name)
                && !others.contains { other in other.score == file.url }
        }
        guard let new: ImportFile else {
            return self
        }
        var song: Self = self
        song.choose(score: new.url)
        return song
    }

    /// Returns the recordings of the song after new ones came, where a new version of a file keeps its part.
    ///
    /// - Parameter new: The parts that the new recordings have by their sound and their names.
    /// - Returns: The recordings of the band and of the drums.
    func recordings(after new: RecordingPair) -> (band: URL?, drums: URL?) {
        let hasDrumsAsBand: Bool = keeps(new.band, as: .drums, besides: new.drums)
        let hasBandAsDrums: Bool = keeps(new.drums, as: .band, besides: new.band)
        guard hasDrumsAsBand || hasBandAsDrums else {
            return (new.band?.url ?? recordings[.band], new.drums?.url ?? recordings[.drums])
        }
        // The other recording gets the other part, unless its name or its sound says that it does not hold it.
        let band: ImportFile? = hasBandAsDrums || new.drums?.part == nil ? new.drums : nil
        let drums: ImportFile? = hasDrumsAsBand || new.band?.part == nil ? new.band : nil
        return (band?.url ?? recordings[.band], drums?.url ?? recordings[.drums])
    }

    /// Tells whether a new version of a file keeps its part although its name or its sound says the other one.
    private func keeps(_ file: ImportFile?, as part: RecordingPart, besides other: ImportFile?) -> Bool {
        guard let file: ImportFile, file.url == recordings[part] else {
            return false
        }
        // If the drummer chose nothing, a recording that came alone is the song only until another one clearly is.
        return confirmed.contains(file.url)
            || file.part == nil && (part == .drums || other?.part == nil)
    }

    /// Returns the files of the song, where only its name lets another file take a place that is still empty.
    ///
    /// - Parameters:
    ///   - leftovers: The recordings that belong to no song.
    ///   - shelf: The library that the song is for.
    /// - Returns: The files.
    func files(filledWith leftovers: [ImportFile], for shelf: SongShelf) -> SongFiles {
        let fitting: [ImportFile] = leftovers.filter { file in
            file.album == album && !refused.contains(file.url)
                && names.contains { name in PartName.areOfSameSong(name, file.name) }
        }
        let pair: RecordingPair = .init(fitting)
        let titles: [String] = names.map { name in PartName(name).title }.filter { title in !title.isEmpty }
        // A song of the library keeps its name for itself.
        let title: String? = titles.first { title in
            shelf.earlierVersion(named: title, in: album) == nil
        }
        return SongFiles(
            name: title ?? titles.last ?? names.first ?? "",
            album: album,
            midi: score,
            audio: recordings[.band] ?? pair.band?.url,
            drums: recordings[.drums] ?? pair.drums?.url
        )
    }
}
