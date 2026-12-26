@testable import Notation

/// One view of the sample song on one screen.
enum Scene: String, CaseIterable {
    case fillOnItsSide = "fill-on-its-side"
    case fillUpright = "fill-upright"
    case songEndUpright = "song-end-upright"
    case songOnItsSide = "song-on-its-side"
    case songOnSmallScreen = "song-on-small-screen"

    /// The sizes of the stages in points and the times that the pictures show, in sixteenth notes.
    private enum Metrics {
        static let uprightWidth: Double = 412
        static let uprightHeight: Double = 480
        static let wideWidth: Double = 830
        static let wideHeight: Double = 250
        static let smallWidth: Double = 351
        static let smallHeight: Double = 220
        static let fillWithRunUp: Range<Double> = 32..<80
        static let song: Range<Double> = 0..<140
        static let betweenHits: Double = 54.6
        static let onFastHit: Double = 60.7
        static let onHiHat: Double = 20
        static let onCymbal: Double = 86.2
        static let inEighthNotes: Double = 113
    }

    /// The stage of the largest iPhone, upright or on its side, or that of a small one.
    var stage: Stage {
        switch self {
        case .fillOnItsSide, .songOnItsSide:
            Stage(width: Metrics.wideWidth, height: Metrics.wideHeight)

        case .fillUpright, .songEndUpright:
            Stage(width: Metrics.uprightWidth, height: Metrics.uprightHeight)

        case .songOnSmallScreen:
            Stage(width: Metrics.smallWidth, height: Metrics.smallHeight)
        }
    }

    /// The time that is played.
    var position: Double {
        switch self {
        case .fillOnItsSide:
            Metrics.onFastHit

        case .fillUpright:
            Metrics.betweenHits

        case .songEndUpright:
            Metrics.inEighthNotes

        case .songOnItsSide:
            Metrics.onCymbal

        case .songOnSmallScreen:
            Metrics.onHiHat
        }
    }

    /// The part of the song that the view shows.
    var excerpt: Excerpt {
        let song = SampleSong.song
        let range =
            switch self {
            case .fillOnItsSide, .fillUpright:
                Metrics.fillWithRunUp

            case .songEndUpright, .songOnItsSide, .songOnSmallScreen:
                Metrics.song
            }
        return Excerpt(range: range, measures: song.measures, fills: song.fills, visibility: .all)
    }
}
