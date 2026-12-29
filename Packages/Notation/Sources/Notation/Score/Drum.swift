/// A drum or a cymbal; the number of each one says how high it stands in a row, from the bottom to the top.
public enum Drum: Int, CaseIterable, Sendable {
    /// The china cymbal.
    case china = 12
    /// The lowest tom, which stands on the floor.
    case floorTom = 2
    /// The highest tom.
    case highTom = 5
    /// The closed hi-hat, hit with a stick.
    case hiHat = 7
    /// The hi-hat closed by the foot, which looks like the closed one.
    case hiHatPedal = 6
    /// The bass drum.
    case kick = 0
    /// The crash cymbal on the left.
    case leftCrash = 13
    /// The tom above the floor tom.
    case lowTom = 3
    /// The tom between the low and the high one.
    case middleTom = 4
    /// The open hi-hat, which rings on.
    case openHiHat = 8
    /// Everything that no other case names, such as a cowbell.
    case other = 11
    /// The ride cymbal.
    case ride = 9
    /// The bell in the middle of the ride cymbal.
    case rideBell = 10
    /// The crash cymbal on the right.
    case rightCrash = 15
    /// The snare drum.
    case snare = 1
    /// The splash cymbal.
    case splash = 14

    /// Whether the hands play the drum and it has a skin: the snare and the toms.
    var isSkin: Bool {
        [.snare, .floorTom, .lowTom, .middleTom, .highTom].contains(self)
    }

    /// Whether a foot plays the drum, so that the hands go on to their next hit.
    var isFoot: Bool { self == .kick || self == .hiHatPedal }

    /// Whether the hit keeps the time and rings on, so that it sounds unlike the others on its line.
    var rings: Bool { self == .openHiHat || self == .rideBell }

    /// Whether the drum is a cymbal that sets an accent.
    var isAccent: Bool { Lane(self).isAccent }
}
