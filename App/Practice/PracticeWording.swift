import PracticeCore

/// The words that the practice screen shows for the state of a session.
struct PracticeWording {
    /// What stands beside the words for the parts of the song.
    enum Status: Equatable {
        /// The number of the bar that plays, and how many bars its section has.
        case bar(Int, count: Int)
        /// The name of the section that starts soon.
        case next(String)
    }

    /// The number of bars before a new section in which the screen names it.
    private static let announcedBars: Int = 2
    /// The number of bars after an own range in which the screen still offers it.
    private static let barsNearRange: Int = 2

    /// The state of practicing.
    let session: PracticeSession

    /// The song that the drummer practices.
    private var song: Song { session.song }

    /// The section that plays.
    private var playedSection: Section { song.sections[song.sectionIndex(at: session.position)] }

    /// The number of the bar that plays, counted from the start of its section.
    private var barNumber: Int {
        song.practiceBarIndex(at: session.position) - playedSection.bars.lowerBound + 1
    }

    /// The chosen tempo, such as `120 BPM`.
    var tempo: String { "\(session.beatsPerMinute) BPM" }

    /// Tells whether the song plays at its original tempo.
    var isOriginalTempo: Bool { session.tempoRatio == 1 }

    /// The original tempo, such as `Original 160`, or only the word if the song plays at that tempo.
    var originalTempo: String {
        isOriginalTempo ? "Original" : "Original \(session.originalBeatsPerMinute)"
    }

    /// The bars that the drummer marked, as long as the music is in or near them, or else nothing.
    private var offeredBars: Range<Int>? {
        session.ownBars.flatMap { bars in
            let isNear: Bool =
                switch session.stage {
                case .bars:
                    true

                case .fill:
                    false

                case .section:
                    session.section.bars.contains(bars.lowerBound)

                case .song:
                    (bars.lowerBound..<bars.upperBound + Self.barsNearRange)
                        .contains(song.practiceBarIndex(at: session.position))
                }
            return isNear ? bars : nil
        }
    }

    /// The name of the smallest part of the song that the drummer can choose now, or nothing if there is none.
    ///
    /// That is an own range such as `Bars 3–6`, or else a fill such as `Fill 2`.
    var smallestPart: String? {
        offeredBars.map(name) ?? session.spot.map { spot in "Fill \(spot.number)" }
    }

    /// What the drummer practices after choosing the smallest part.
    var smallestStage: PracticeStage { offeredBars == nil ? .fill : .bars }

    /// The name of the chosen section, or in the whole song of the one that plays.
    var sectionName: String {
        song.name(of: session.stage == .song ? playedSection : session.section)
    }

    /// What the drummer practices, for VoiceOver.
    var target: String {
        switch session.stage {
        case .bars, .fill:
            smallestPart ?? sectionName

        case .section:
            sectionName

        case .song:
            "Whole song"
        }
    }

    /// Where the song stands, or what comes next, while the whole song plays.
    var status: Status {
        let left: Int = playedSection.bars.count - barNumber
        let next: Int = playedSection.index + 1
        return left < Self.announcedBars && next < song.sections.count
            ? .next(song.name(of: song.sections[next]))
            : .bar(barNumber, count: playedSection.bars.count)
    }

    /// Where the song stands, in one sentence for VoiceOver.
    var place: String {
        "\(song.name(of: playedSection)), bar \(barNumber) of \(playedSection.bars.count)"
    }

    /// The name of some bars, such as `Bars 3–6`, `4 bars` across two sections, or the name of a whole section.
    private func name(ofBars bars: Range<Int>) -> String {
        let first: Section = section(ofBar: bars.lowerBound)
        let last: Section = section(ofBar: bars.upperBound - 1)
        guard first.index == last.index else {
            return "\(bars.count) bars"
        }
        guard bars != first.bars else {
            return song.name(of: first)
        }
        let start: Int = bars.lowerBound - first.bars.lowerBound + 1
        return bars.count == 1 ? "Bar \(start)" : "Bars \(start)–\(start + bars.count - 1)"
    }

    /// The section that a bar belongs to.
    private func section(ofBar index: Int) -> Section {
        song.sections[song.sectionIndex(at: song.practiceBars[index].range.lowerBound)]
    }
}
