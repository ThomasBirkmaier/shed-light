@testable import PracticeCore

extension SongPlacement {
    private static let barSeconds: Double = 2

    /// Creates a placement behind bars of 2 seconds that no sure comparison came before.
    init(leadIn: Int, audioOffset: Double, source: PlacementSource) {
        self.init(
            leadIn: leadIn,
            audioOffset: audioOffset,
            start: audioOffset + Double(leadIn / TimeSignature.standard.ticksPerBar) * Self.barSeconds,
            source: source,
            measuredStart: nil
        )
    }

    /// Creates the placement that follows from another comparison of a recording with its song.
    init(of alignment: AudioAlignment, for song: Song) {
        self.init(of: alignment, for: song, after: song.placement)
    }
}
