/// A beat of the count-in before a round.
struct CountIn: Equatable {
    /// The number of the beat that sounds, counted from 1.
    let beat: Int
    /// The number of all beats of the count-in.
    let beatCount: Int
}
