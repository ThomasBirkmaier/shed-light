import Notation
import PracticeCore

/// What the pictures of the song show.
extension PracticeModel {
    /// The bars that repeat on the screen, or nothing if the whole song does.
    var shownLoop: PositionRange? { shown.stage == .song ? nil : shown.loop }

    /// The bars that repeated before the whole song did, or nothing if there are none.
    var shownRestingLoop: PositionRange? { shown.stage == .song ? restingLoop?.range : nil }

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
        SongLineScene(
            place: place.sixteenths,
            loop: shownLoop?.sixteenths,
            restingLoop: shownRestingLoop?.sixteenths,
            notes: stage?.camera.shownPart,
            stick: stage?.stick ?? 0,
            isAside: stage?.camera.isAside == true,
            isScrubbed: preview?.kind == .scrub
        )
    }

    /// The place that the drummer heard with the last look at the player, or the one that a finger moves to.
    var place: PracticeCore.Position {
        preview?.kind == .scrub ? shown.position : heardPosition ?? session.position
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
