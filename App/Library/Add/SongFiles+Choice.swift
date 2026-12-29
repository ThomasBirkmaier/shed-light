import Foundation
import SongFolder

extension SongFiles {
    /// Returns the song without the recordings that the drummer gave to another one.
    ///
    /// The drummer can have given a file with the same name to the other song. Then the song keeps its own.
    ///
    /// - Parameters:
    ///   - taken: The files that the drummer gave to other songs.
    ///   - free: The recordings that no song has.
    /// - Returns: The song.
    func without(_ taken: Set<URL>, among free: [ImportFile]) -> Self {
        guard !taken.isDisjoint(with: recordings) else {
            return self
        }
        let kept: (URL) -> URL? = { place in
            let file: ImportFile = .init(url: place, kind: .audio, album: album)
            return taken.contains(place) ? free.last(where: file.isEarlierVersion)?.url : place
        }
        let band: URL? = audio.flatMap(kept)
        let kit: URL? = drums.flatMap(kept)
        return Self(
            name: ImportFile(url: band ?? kit ?? midi, kind: .audio, album: album).songTitle,
            album: album,
            midi: midi,
            audio: band,
            drums: kit
        )
    }
}
