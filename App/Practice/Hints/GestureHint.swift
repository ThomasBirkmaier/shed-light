/// A gesture of the practice screen that nothing else on the screen shows.
struct GestureHint: Identifiable {
    /// All gestures in the order in which a drummer needs them.
    static let all: [Self] = [
        Self(
            title: "Tap the notes",
            text: "Starts or stops the song. Double-tap to start from the beginning.",
            motif: .tapNotes
        ),
        Self(
            title: "Drag the notes",
            text: "Left or right moves through the song. Up zooms in, down zooms out.",
            motif: .dragNotes
        ),
        Self(
            title: "Drag above the notes",
            text: "Loops the bars you mark. Tap there to turn the loop off or on. Drag an end to change it.",
            motif: .markBars
        ),
        Self(
            title: "Tap a section below the notes",
            text: "Loops that section. Tap it again to turn the loop off.",
            motif: .tapSection
        ),
        Self(
            title: "Drag below the notes",
            text: "Moves through the song. If a loop is on, it stays on while you look around.",
            motif: .dragSong
        ),
        Self(
            title: "Drag the tempo",
            text: """
                Moves in steps of 5 BPM. Tap to switch to the original tempo and back. In landscape, the controls are \
                next to the camera: tap there or pull them out.
                """,
            motif: .dragTempo
        )
    ]

    /// What the finger does.
    let title: String
    /// What happens then.
    let text: String
    /// The moving picture of the gesture.
    let motif: GestureMotif

    /// Tells the gesture from the others.
    var id: String { title }
}
