@testable import PracticeCore

extension Sketch {
    /// A bar of 4/4 with an ordinary beat.
    static let groove: Bar = [
        .hiHatClosed: "x-x-x-x-x-x-x-x-",
        .snare: "----X-------X---",
        .kick: "X-------X-------"
    ]

    /// Another ordinary beat.
    static let otherGroove: Bar = [
        .ride: "x-x-x-x-x-x-x-x-",
        .snare: "--------X-------",
        .kick: "X-X---X---X---X-"
    ]

    /// The first beat with a fill on the toms from its third quarter note.
    static let fill: Bar = [
        .hiHatClosed: "x-x-x-x---------",
        .snare: "----X-----------",
        .kick: "X---------------",
        .tom1: "--------XXXX----",
        .floorTom: "------------XXXX"
    ]

    /// The first beat with a fill on the snare from its third quarter note.
    static let otherFill: Bar = [
        .hiHatClosed: "x-x-x-x---------",
        .snare: "----X---XXXXXXXX",
        .kick: "X---------------"
    ]

    /// A bar of 4/4 without a stroke.
    static let rest: Bar = [.snare: "----------------"]

    /// The first beat in 3/4.
    static let waltz: Bar = [
        .hiHatClosed: "x-x-x-x-x-x-",
        .snare: "----X-------",
        .kick: "X-------X---"
    ]

    /// A bar of a single quarter note.
    static let quarter: Bar = [.hiHatClosed: "x-x-"]

    /// Eight bars of the beat, with a fill in the last one.
    static let phrase: [Bar] = [groove, groove, groove, groove, groove, groove, groove, fill]

    /// Eight bars of the other beat, with another fill in the last one.
    static let otherPhrase: [Bar] = [
        otherGroove, otherGroove, otherGroove, otherGroove, otherGroove, otherGroove, otherGroove, otherFill
    ]

    /// Eight bars of the beat without a fill.
    static let plainPhrase: [Bar] = phrase.dropLast() + [groove]

    /// A song of three sections with eight bars each; fills lead into the second and the third one.
    static let threeSections: Self = {
        let names: [String] = ["Verse", "Chorus", "Verse"]
        let starts: [Int] = [0, phrase.count, phrase.count + otherPhrase.count]
        return Self(
            bars: phrase + otherPhrase + plainPhrase,
            markers: Dictionary(uniqueKeysWithValues: zip(starts, names))
        )
    }()

    /// The same song with another bar of the beat before it.
    static let laterSections: Self = threeSections.behind([groove])

    /// The same song behind a bar of 3/4.
    static let pickedUpSections: Self = threeSections.behind([waltz])

    /// The same song behind 8 bars of 2.5 seconds.
    static let slowlyStartedSections: Self = {
        let tempo: Int = 96
        var song: Self = threeSections.behind(plainPhrase)
        song.tempos[0] = tempo
        return song
    }()

    /// The same song with bars of 1.5 seconds.
    static let fastSections: Self = {
        let tempo: Int = 160
        return Self(bars: threeSections.bars, markers: threeSections.markers, tempos: [0: tempo])
    }()
}
