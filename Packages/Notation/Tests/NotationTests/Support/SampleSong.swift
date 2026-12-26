@testable import Notation

/// A short song that was written for the tests and holds every figure that the styles draw.
enum SampleSong {
    /// The start of the groove, which a crash marks.
    private static let firstBar = Tab.groove([
        .leftCrash: "X---",
        .hiHat: "x-x-x-x-x-x-x-x-",
        .snare: "----X--o-o--X---",
        .kick: "X-----X-X--X----"
    ])
    /// The groove with a hi-hat and soft hits on the snare.
    private static let groove = Tab.groove([
        .hiHat: "x-x-x-x-x-x-x-x-",
        .snare: "----X--o-o--X---",
        .kick: "X-----X-X--X----"
    ])
    /// A fill around all toms, with a triplet and two fast doubles.
    private static let fill = Tab.fill([
        .highTom: "----XX----------",
        .middleTom: "------XX--------",
        .lowTom: "------XXX---",
        .floorTom: "------------------------XXXXX-X-",
        .snare: "XXXX------------",
        .kick: "----X---X-------"
    ])
    /// The start of a long chain of kicks.
    private static let carpetStart = Tab.groove([
        .rightCrash: "X---X---X---X---",
        .snare: "--------X-------",
        .kick: "XXXXXXXXXXXXXXXX"
    ])
    /// The middle of the long chain of kicks.
    private static let carpetMiddle = Tab.groove([
        .splash: "X---------------",
        .rightCrash: "----X---X---X---",
        .snare: "--------X-------",
        .kick: "XXXXXXXXXXXXXXXX"
    ])
    /// The end of the long chain of kicks.
    private static let carpetEnd = Tab.groove([
        .china: "X---X---X---X---",
        .rightCrash: "X---------------",
        .snare: "--------X-------",
        .other: "--X---X---------",
        .kick: "XXXXXXXXXXXXXXXX"
    ])
    /// A fill in a bar of six eighth notes.
    private static let shortFill = Tab.shortFill([
        .floorTom: "------XXXXXX",
        .snare: "XXXXXX------"
    ])
    /// The last bar with a ride.
    private static let ending = Tab.groove([
        .ride: "x---x---x---x---",
        .snare: "----x-----------",
        .kick: "X---------X-----"
    ])

    /// The song: a groove, a part with a carpet of kicks, and an ending.
    static let song = TabSong([
        firstBar, groove, groove, fill,
        carpetStart, carpetMiddle, carpetEnd,
        shortFill, ending
    ])
}
