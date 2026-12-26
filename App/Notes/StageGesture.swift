import PracticeCore

/// Something that a drummer does on the stage.
enum StageGesture: Equatable {
    /// Takes the mark away.
    case cancelMark

    /// Takes the next step on the way to the whole song.
    case confirm

    /// Loops the marked bars.
    case loop(from: Position, upTo: Position)

    /// Marks the bars from one place to another while the finger moves.
    case mark(from: Position, upTo: Position)

    /// Goes this number of places forward, or back if it is negative.
    case skip(Int)

    /// Goes this number of tempo steps up, or down if it is negative.
    case stepTempo(Int)

    /// Starts or stops the song.
    case toggle

    /// Shows the whole song.
    case zoomOut
}
