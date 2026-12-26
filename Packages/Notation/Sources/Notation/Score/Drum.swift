/// A drum or a cymbal; the number of each one says how high it stands in a row, from the bottom to the top.
public enum Drum: Int, CaseIterable, Sendable {
    /// The china cymbal.
    case china = 12
    /// The lowest tom, which stands on the floor.
    case floorTom = 2
    /// The highest tom.
    case highTom = 5
    /// The hi-hat, open or closed.
    case hiHat = 6
    /// The bass drum.
    case kick = 0
    /// The crash cymbal on the left.
    case leftCrash = 9
    /// The tom above the floor tom.
    case lowTom = 3
    /// The tom between the low and the high one.
    case middleTom = 4
    /// Everything that no other case names, such as a cowbell.
    case other = 8
    /// The ride cymbal and its bell.
    case ride = 7
    /// The crash cymbal on the right.
    case rightCrash = 10
    /// The snare drum.
    case snare = 1
    /// The splash cymbal.
    case splash = 11

    /// Whether the hands play the drum and it has a skin: the snare and the toms.
    var isSkin: Bool {
        [.snare, .floorTom, .lowTom, .middleTom, .highTom].contains(self)
    }

    /// Whether the drum is a cymbal that sets an accent.
    var isAccent: Bool {
        [.leftCrash, .rightCrash, .splash, .china].contains(self)
    }
}
