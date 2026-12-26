import SwiftUI

/// The moving picture of a gesture: a finger on the notes, on the small picture of the song or on the tempo.
struct GestureSign: View {
    /// The measures of the picture in points, from its upper left corner.
    private enum Metrics {
        static let width: CGFloat = 72
        static let height: CGFloat = 56
        static let lineWidth: CGFloat = 1.2
        static let songLineWidth: CGFloat = 1.6
        static let strongLineWidth: CGFloat = 3
        static let tempoLineWidth: CGFloat = 4
        /// The radius of a finger and half of its way.
        static let finger: CGFloat = 6
        static let reach: CGFloat = 18
        /// The space around the notes, how much lower they lie below a line, and the rounding of their corners.
        static let notesInset: CGFloat = 6
        static let notesDrop: CGFloat = 12
        static let radius: CGFloat = 6
        /// The small picture of the song: the space beside it, its lower edge, and its hits.
        static let songInset: CGFloat = 4
        static let songBottom: CGFloat = 34
        static let soft: CGFloat = 8
        static let loud: CGFloat = 16
        static let crash: CGFloat = 22
        static let hits: [CGFloat] = [soft, loud, soft, soft, crash, loud, soft, soft, loud, soft]
        static let hitSpace: CGFloat = 6
        static let hitBottom: CGFloat = 32
        static let songFingerTop: CGFloat = 24
        /// The line above the bars that repeat: half of its length, and its place above the notes.
        static let loopReach: CGFloat = 15
        static let loopTop: CGFloat = 9
        /// The name of a section below the song, and the finger on this section.
        static let nameStart: CGFloat = 12
        static let nameEnd: CGFloat = 34
        static let nameTop: CGFloat = 46
        static let sectionFinger: CGFloat = 23
        /// The bar for the tempo and the finger above it.
        static let tempoTop: CGFloat = 40
        static let tempoFingerTop: CGFloat = 22
    }

    /// The gesture.
    let motif: GestureMotif

    /// Tells whether the drummer wants less motion.
    @Environment(\.accessibilityReduceMotion)
    private var hasLessMotion: Bool

    var body: some View {
        TimelineView(.animation(paused: hasLessMotion)) { timeline in
            let motion: GestureMotion = .init(
                after: hasLessMotion ? nil : timeline.date.timeIntervalSinceReferenceDate
            )
            Canvas { context, _ in draw(in: context, at: motion) }
        }
        .frame(width: Metrics.width, height: Metrics.height)
        .accessibilityHidden(true)
    }

    /// Draws the picture at one moment.
    private func draw(in context: GraphicsContext, at motion: GestureMotion) {
        let middle: CGPoint = .init(x: Metrics.width.half, y: Metrics.height.half)
        switch motif {
        case .dragNotes:
            drawNotes(droppedBy: 0, in: context)
            drawFinger(x: middle.x + slide(motion), y: middle.y, opacity: motion.drag, in: context)

        case .dragSong:
            drawSong(in: context)
            let finger: CGFloat = middle.x + slide(motion)
            drawFinger(x: finger, y: Metrics.songFingerTop, opacity: motion.drag, in: context)

        case .dragTempo:
            let left: CGFloat = Metrics.notesInset
            let finger: CGFloat = middle.x + slide(motion)
            drawLine(from: left, to: Metrics.width - left, y: Metrics.tempoTop, in: context)
            drawLine(from: left, to: finger, y: Metrics.tempoTop, in: context, width: Metrics.tempoLineWidth)
            drawFinger(x: finger, y: Metrics.tempoFingerTop, opacity: motion.drag, in: context)

        case .markBars:
            drawNotes(droppedBy: Metrics.notesDrop, in: context)
            drawLoop(y: Metrics.loopTop, share: motion.length, in: context)

        case .tapNotes:
            drawNotes(droppedBy: 0, in: context)
            drawFinger(x: middle.x, y: middle.y, opacity: motion.tap, in: context)

        case .tapSection:
            drawSong(in: context)
            drawLine(
                from: Metrics.nameStart,
                to: Metrics.nameEnd,
                y: Metrics.nameTop,
                in: context,
                width: Metrics.strongLineWidth
            )
            drawFinger(x: Metrics.sectionFinger, y: Metrics.songFingerTop, opacity: motion.tap, in: context)
        }
    }

    /// Returns how far a moving finger is from the middle of its way.
    private func slide(_ motion: GestureMotion) -> CGFloat {
        Metrics.reach * (1 - motion.place - motion.place)
    }

    /// Draws the place of the notes.
    private func drawNotes(droppedBy drop: CGFloat, in context: GraphicsContext) {
        let place: CGRect = .init(
            x: Metrics.notesInset,
            y: Metrics.notesInset + drop,
            width: Metrics.width - Metrics.notesInset - Metrics.notesInset,
            height: Metrics.height - Metrics.notesInset - Metrics.notesInset - drop
        )
        stroke(Path(roundedRect: place, cornerRadius: Metrics.radius), width: Metrics.lineWidth, in: context)
    }

    /// Draws the small picture of a song.
    private func drawSong(in context: GraphicsContext) {
        let left: CGFloat = Metrics.songInset
        drawLine(from: left, to: Metrics.width - left, y: Metrics.songBottom, in: context)
        let hits: Path = .init { path in
            for (index, height): (Int, CGFloat) in Metrics.hits.enumerated() {
                let place: CGFloat = left + Metrics.hitSpace * CGFloat(index + 1)
                path.move(to: CGPoint(x: place, y: Metrics.hitBottom))
                path.addLine(to: CGPoint(x: place, y: Metrics.hitBottom - height))
            }
        }
        stroke(hits, width: Metrics.songLineWidth, in: context)
    }

    /// Draws the line above the bars that repeat, which grows out of its middle.
    private func drawLoop(y top: CGFloat, share: Double, in context: GraphicsContext) {
        if share > 0 {
            let reach: CGFloat = Metrics.loopReach * share
            drawLine(
                from: Metrics.width.half - reach,
                to: Metrics.width.half + reach,
                y: top,
                in: context,
                width: Metrics.strongLineWidth
            )
        }
    }

    /// Draws a line from the left to the right.
    private func drawLine(
        from start: CGFloat,
        to end: CGFloat,
        y top: CGFloat,
        in context: GraphicsContext,
        width: CGFloat = Metrics.lineWidth
    ) {
        let line: Path = .init { path in
            path.move(to: CGPoint(x: start, y: top))
            path.addLine(to: CGPoint(x: end, y: top))
        }
        stroke(line, width: width, in: context)
    }

    /// Draws a path with round ends.
    private func stroke(_ path: Path, width: CGFloat, in context: GraphicsContext) {
        context.stroke(
            path,
            with: .color(.ink),
            style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
        )
    }

    /// Draws a finger.
    private func drawFinger(x left: CGFloat, y top: CGFloat, opacity: Double, in context: GraphicsContext) {
        let place: CGRect = .init(
            x: left - Metrics.finger,
            y: top - Metrics.finger,
            width: Metrics.finger + Metrics.finger,
            height: Metrics.finger + Metrics.finger
        )
        context.fill(Path(ellipseIn: place), with: .color(.ink.opacity(opacity)))
    }
}
