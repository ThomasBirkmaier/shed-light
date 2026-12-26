import CoreGraphics

/// A copy of the images of the song that the line shows in a window of its own.
enum SongLineCopy: CaseIterable {
    /// The fields of the fills and the lines of the bars in the whole song.
    case ground
    /// The same in the bars that repeat, on their lighter ground.
    case loopGround
    /// The hits of the bars that repeat.
    case loopHits
    /// The hits of the whole song, which are pale.
    case paleHits
    /// The hits of the bars that the notes above show.
    case shownHits
    /// The fields and the lines in the section under a finger, on its lighter ground.
    case touchedGround
    /// The hits of the section under a finger.
    case touchedHits

    /// Returns the image of some bars that belongs to this copy.
    func image(in tile: SongLineTile) -> CGImage? {
        switch self {
        case .ground:
            tile.ground

        case .loopGround, .touchedGround:
            tile.loopGround

        case .loopHits, .paleHits, .shownHits, .touchedHits:
            tile.hits
        }
    }
}
