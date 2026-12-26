/// A gesture of the practice screen that nothing else on the screen shows.
struct GestureHint: Identifiable {
    /// All gestures in the order in which a drummer needs them.
    static let all: [Self] = [
        Self(
            title: "Tap the notes",
            text: "Starts at the stick, and once more stops. Twice at once plays from the beginning.",
            motif: .tapNotes
        ),
        Self(
            title: "Drag the notes",
            text: "To the side moves the place. Up brings the notes closer, down shows more of the song.",
            motif: .dragNotes
        ),
        Self(
            title: "Drag above the notes",
            text: "Marks the bars that repeat. A tap turns them off and on. Drag an end to change them.",
            motif: .markBars
        ),
        Self(
            title: "Tap a section of the small song",
            text: "It repeats from its start to its end. Tap it again to let go.",
            motif: .tapSection
        ),
        Self(
            title: "Drag the small song",
            text: "Moves the place. While bars repeat, it only shows what lies around them.",
            motif: .dragSong
        ),
        Self(
            title: "Drag the tempo",
            text: """
                Stops at every 5 BPM. A tap switches to the original tempo and back. On its side, the iPhone keeps \
                the controls in the camera island: tap beside it or pull them out.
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
