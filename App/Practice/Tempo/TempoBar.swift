import PracticeCore
import SwiftUI

/// The bar that shows the tempo; a line on it marks the original one as long as the song plays at another.
struct TempoBar: View {
    /// The height of the bar with its line in points.
    private static let height: CGFloat = 36

    /// The state of practicing that the screen shows.
    let session: PracticeSession
    /// Tells whether a finger changes the tempo.
    let isDragged: Bool

    var body: some View {
        ValueBar(
            share: session.share(ofTempo: session.beatsPerMinute),
            notch: session.tempoRatio == 1 ? nil : session.share(ofTempo: session.originalBeatsPerMinute),
            axis: .horizontal,
            isMuted: false,
            isDragged: isDragged
        )
        .frame(height: Self.height)
    }
}
