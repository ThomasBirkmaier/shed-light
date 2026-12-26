/// Bars of which the drummer let go, and that a touch can bring back.
struct RestingLoop: Equatable {
    /// The bars in sixteenth notes from the start of the song.
    let range: Range<Double>
    /// Tells whether the drummer marked these bars, so that they are no section.
    let isMarking: Bool
    /// Tells whether other bars that lie at the same place repeat, so that this line needs a height of its own.
    let isLifted: Bool
    /// Tells whether these bars repeat again as soon as the others do not.
    let isWaiting: Bool
}
