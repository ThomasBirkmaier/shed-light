import Notation
import SwiftUI

/// A small picture of the notes in one style: two beats around the drums, drawn by the same code as the notes.
struct StylePreview: View {
    /// The measures of the picture in points unless a comment says otherwise.
    private enum Metrics {
        /// The width of a sixteenth note.
        static let step: Double = 9
        /// The stage of which the picture is a part.
        static let stageWidth: Double = 480
        static let stageHeight: Double = 138
        /// The upper edge of the part that shows, which leaves the numbers of the beats out.
        static let top: CGFloat = 71
        static let height: CGFloat = 67
        static let width: CGFloat = 80
        /// The space before the first hit, into which the round signs reach.
        static let lead: CGFloat = 7
    }

    /// The hits of the picture: from the snare over the toms with a kick on each beat.
    private static let song: NotedSong = .init(
        measures: [Measure(start: 0, end: length, beatLength: beat, number: 1, caption: "")],
        fills: [],
        score: Score(strokes: hands + feet)
    )
    /// The hits of the hands, two on each drum, and those of the foot.
    private static let hands: [Stroke] = drums.enumerated().map { step, drum in
        Stroke(position: Double(step), drum: drum, velocity: loudness)
    }
    private static let feet: [Stroke] = [0, beat].map { position in
        Stroke(position: position, drum: .kick, velocity: loudness)
    }
    /// The drums that the hands play, one for each sixteenth note.
    private static let drums: [Drum] = [
        .snare, .snare, .highTom, .highTom, .middleTom, .middleTom, .lowTom, .lowTom
    ]
    /// The length of the picture and of a beat in sixteenth notes.
    private static let length: Double = 8
    private static let beat: Double = 4
    /// How hard the hits are, from 1 to 127.
    private static let loudness: Int = 100

    /// The style.
    let style: NotationStyle

    /// Tells whether the screen is light or dark.
    @Environment(\.colorScheme)
    private var colorScheme: ColorScheme

    /// The row of notes that the picture shows a part of.
    private var picture: (any RowPicture)? {
        let layout: StageLayout = .init(
            song: Self.song,
            visibility: .all,
            stage: Stage(width: Metrics.stageWidth, height: Metrics.stageHeight, isWide: true),
            style: style,
            scale: Metrics.step
        )
        return layout.rows.first.map(style.picture)
    }

    var body: some View {
        Canvas { context, size in
            guard let picture: any RowPicture else {
                return
            }
            let scale: CGFloat = min(size.width / Metrics.width, size.height / Metrics.height)
            context.scaleBy(x: scale, y: scale)
            context.translateBy(x: Metrics.lead - picture.x(of: 0), y: -Metrics.top)
            context.withCGContext { context in
                MarkPainter.draw(
                    picture.ground(during: nil) + picture.hits(),
                    in: context,
                    appearance: colorScheme == .light ? .light : .dark
                )
            }
        }
        .aspectRatio(CGSize(width: Metrics.width, height: Metrics.height), contentMode: .fit)
        .accessibilityHidden(true)
    }
}
