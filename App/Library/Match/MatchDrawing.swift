import CoreFoundation
import Notation
import PracticeCore

/// Finds the places of everything in the picture of the notes and their recording.
struct MatchDrawing {
    /// The measures of the picture in points.
    private enum Metrics {
        /// The width of a bar of the recording, and the space from one to the next.
        static let soundWidth: Double = 1.1
        static let soundStep: Double = 1.5
        /// The width of a line.
        static let lineWidth: Double = 1
        /// The space between two beats from which each beat has a line.
        static let leastBeat: Double = 9
    }

    /// The lines at the starts of the bars and at the other beats.
    struct Lines: Equatable {
        /// The places of the bars from the left.
        var bars: [Double] = []
        /// The places of the other beats from the left.
        var beats: [Double] = []
    }

    /// Decides what the picture shows.
    let camera: MatchCamera

    /// Draws how loud the recording is, from the left to the right.
    ///
    /// The bars belong to moments of the recording, not to places in the picture, so that they keep their heights while
    /// the picture runs.
    func sound(of outline: SoundOutline) -> [Box] {
        let top: Double = MatchCamera.Metrics.top
        let center: Double = (camera.middle + top).half
        let reach: Double = (camera.middle - top).half - MatchCamera.Metrics.soundMargin
        let step: Double = Metrics.soundStep / camera.scale
        let visible: Range<Double> = camera.visibleSound
        let first: Int = .init((max(visible.lowerBound, 0) / step).rounded(.down))
        let last: Int = .init((max(visible.upperBound, 0) / step).rounded(.up))
        return (first..<max(first, last)).compactMap { index in
            let start: Double = Double(index) * step
            let height: Double = outline.loudness(in: start..<start + step) * reach
            guard height > 0 else {
                return nil
            }
            return Box(
                x: camera.x(ofSound: start),
                y: center - height,
                width: Metrics.soundWidth,
                height: height + height
            )
        }
    }

    /// Returns the indices of the bars that the picture shows.
    func bars(of song: PracticeCore.Song) -> ClosedRange<Int> {
        let visible: Range<Double> = camera.visible
        let bars: [Int] = [visible.lowerBound, visible.upperBound].map { second in
            song.practiceBarIndex(at: song.tempoMap.position(atSeconds: max(0, second)))
        }
        return bars[0]...max(bars[0], bars[1])
    }

    /// Finds the lines of the bars and the beats, which run through the notes and the recording.
    func lines(of song: PracticeCore.Song) -> Lines {
        var lines: Lines = .init()
        for bar: PracticeBar in song.practiceBars[bars(of: song)] {
            let start: Double = x(of: bar.range.lowerBound, in: song)
            lines.bars.append(start)
            let beat: Int = bar.timeSignature.ticksPerBeat
            let beats: [Double] = stride(from: beat, to: bar.range.length, by: beat).map { ticks in
                x(of: bar.range.lowerBound.advanced(by: ticks), in: song)
            }
            if let first: Double = beats.first, first - start >= Metrics.leastBeat {
                lines.beats += beats
            }
        }
        return lines
    }

    /// Returns a line through both halves of the picture.
    func line(atX x: Double) -> Box {
        Box(
            x: x - Metrics.lineWidth.half,
            y: MatchCamera.Metrics.top,
            width: Metrics.lineWidth,
            height: camera.size.height - MatchCamera.Metrics.top
        )
    }

    /// Returns the place of a time in the song from the left.
    private func x(of position: PracticeCore.Position, in song: PracticeCore.Song) -> Double {
        camera.x(of: song.tempoMap.seconds(at: position))
    }
}
