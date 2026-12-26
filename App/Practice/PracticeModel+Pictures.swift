import Notation
import PracticeCore

/// What the pictures of the song show.
extension PracticeModel {
    /// Everything that decides how the notes look, apart from what plays.
    var notes: NotesContent {
        NotesContent(picture: picture, version: pictureVersion, visibility: visibility, style: style)
    }

    /// Everything that decides how the line of the song looks, apart from what plays.
    var line: SongLineContent {
        SongLineContent(session: shown, picture: picture, version: pictureVersion)
    }

    /// What the line of the song shows now.
    var lineScene: SongLineScene {
        let song: Song = shown.song
        return SongLineScene(
            place: song.barPlace(of: place),
            loop: shownLoop.map(song.barPlaces),
            restingLoop: shownRestingLoop.map(song.barPlaces),
            notes: stageWindow.map(song.barPlaces),
            isAside: isStageAside,
            isScrubbed: preview?.kind == .scrub
        )
    }

    /// The place that the drummer heard with the last look at the player, or the one that a finger moves to.
    var place: PracticeCore.Position {
        preview?.kind == .scrub ? shown.position : heardPosition ?? session.position
    }

    /// How much of the round the drummer has heard, from 0 to 1.
    var roundShare: Double {
        let stretches: [Range<Double>] = session.round.ranges.map(\.sixteenths)
        let length: Double = stretches.map { stretch in stretch.upperBound - stretch.lowerBound }.reduce(0, +)
        let heard: Double = place.sixteenths
        let played: [Double] = stretches.prefix { stretch in stretch.lowerBound <= heard }.map { stretch in
            min(heard, stretch.upperBound) - stretch.lowerBound
        }
        return length > 0 ? played.reduce(0, +) / length : 0
    }

    /// Which notes the stage shows.
    private var visibility: Visibility {
        switch session.settings.notation {
        case .everything:
            .all

        case .fills:
            .fills

        case .memory:
            .beats

        case .structure:
            .order
        }
    }
}
