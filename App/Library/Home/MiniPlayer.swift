import PracticeCore
import SwiftUI

/// The open song at the bottom of the library: what repeats, a button to start and stop, and the way back to the notes.
struct MiniPlayer: View {
    /// The measures of the player in points.
    private enum Metrics {
        static let height: CGFloat = 62
        static let discSide: CGFloat = 42
        static let spacing: CGFloat = 12
        static let discMargin: CGFloat = 10
        static let buttonMargin: CGFloat = 8
        static let largestWidth: CGFloat = 440
        static let sides: CGFloat = 14
        static let bottom: CGFloat = 12
        static let shadowRadius: CGFloat = 11
        static let shadowDistance: CGFloat = 6
    }

    /// The state of the app.
    let app: AppModel
    /// The open song.
    let practice: PracticeModel

    /// The words for the state of the song.
    private var wording: PracticeWording { PracticeWording(session: practice.session) }

    var body: some View {
        HStack(spacing: 0) {
            Button(action: app.closeLibrary) {
                HStack(spacing: Metrics.spacing) {
                    CoverView(
                        art: app.covers.art(of: app.openSong, in: app.shelf?.library ?? .empty),
                        side: Metrics.discSide,
                        radius: Metrics.discSide.half
                    )
                    words
                }
                .padding(.leading, Metrics.discMargin)
                .frame(maxHeight: .infinity)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows the notes")
            .accessibilityIdentifier("practice")
            playButton
                .padding(.trailing, Metrics.buttonMargin)
        }
        .foregroundStyle(.ink)
        .frame(height: Metrics.height)
        .background {
            Capsule()
                .fill(.miniPlayer)
                .stroke(.hairline)
                .shadow(color: .shadow, radius: Metrics.shadowRadius, y: Metrics.shadowDistance)
        }
        .frame(maxWidth: Metrics.largestWidth)
        .modifier(LeastMargins(sides: Metrics.sides, bottom: Metrics.bottom))
    }

    /// The title of the song, and what the drummer practices in it or should know until it plays.
    private var words: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(app.title)
                .font(.system(size: Theme.TextSize.body, weight: .semibold))
            Text(practice.news ?? wording.summary)
                .font(.system(size: Theme.TextSize.detail))
                .monospacedDigit()
                .foregroundStyle(.mutedInk)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Starts and stops the song.
    private var playButton: some View {
        let isPlaying: Bool = practice.session.isPlaying
        return Button(isPlaying ? "Pause" : "Play", systemImage: isPlaying ? "pause.fill" : "play.fill") {
            practice.togglePlayback()
        }
        .buttonStyle(IconButtonStyle(size: Theme.TextSize.title, color: .ink))
    }
}
