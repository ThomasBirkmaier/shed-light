import Foundation
import SongFolder

extension SongFiles {
    /// Returns the song without the recordings that the drummer gave to another one.
    func without(_ taken: Set<URL>) -> Self {
        guard !taken.isDisjoint(with: recordings) else {
            return self
        }
        let band: URL? = audio.flatMap { file in taken.contains(file) ? nil : file }
        let kit: URL? = drums.flatMap { file in taken.contains(file) ? nil : file }
        return Self(
            name: ImportFile(url: band ?? kit ?? midi, kind: .audio, album: album).songTitle,
            album: album,
            midi: midi,
            audio: band,
            drums: kit
        )
    }
}
