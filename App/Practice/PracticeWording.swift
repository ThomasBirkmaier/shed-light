import PracticeCore

/// The words that the practice screen shows for the state of a session.
struct PracticeWording {
    /// The number of percent in the original tempo.
    private static let fullTempo: Double = 100

    /// The state of practicing.
    let session: PracticeSession

    /// The song that the drummer practices.
    private var song: Song { session.song }

    /// The index of the bar that plays.
    private var barIndex: Int { song.practiceBarIndex(at: session.position) }

    /// The section that plays.
    private var playedSection: Section { song.sections[song.sectionIndex(at: session.position)] }

    /// The tempo in percent, such as `70%`.
    var tempo: String { "\(session.tempo)%" }

    /// The number of quarter notes per minute at the chosen tempo, such as `112 BPM`.
    var beatsPerMinute: String {
        let original: Double = song.tempoMap.beatsPerMinute(at: session.position)
        return "\(Int((original * Double(session.tempo) / Self.fullTempo).rounded())) BPM"
    }

    /// The name of what the drummer practices, such as `Fill 2`.
    var targetName: String {
        switch session.stage {
        case .fill, .riff:
            session.spot.map(name) ?? name(of: session.section)

        case .section:
            name(of: session.section)

        case .song:
            "Whole song"
        }
    }

    /// Where to find what the drummer practices, or nothing if its name says it.
    var targetPlace: String? {
        guard let spot: Spot = session.spot, session.stage == .fill || session.stage == .riff else {
            return nil
        }
        return session.stage == .riff ? "in the riff" : place(of: spot)
    }

    /// The name of the section that plays.
    var sectionName: String { name(of: playedSection) }

    /// The bar that plays within its section, such as `bar 3 of 8`.
    var barInSection: String {
        "bar \(barIndex - playedSection.bars.lowerBound + 1) of \(playedSection.bars.count)"
    }

    /// Where the song stands, in one sentence for VoiceOver.
    var stagePlace: String { "\(sectionName), \(barInSection)" }

    /// The time until the next section starts, such as `in 5 bars`.
    var timeToNextSection: String {
        let count: Int = playedSection.bars.upperBound - barIndex
        return count == 1 ? "next" : "in \(count) bars"
    }

    /// The name of the next section, or of the end of the song.
    var nextSectionName: String {
        let next: Int = playedSection.index + 1
        return next < song.sections.count ? name(of: song.sections[next]) : "End"
    }

    /// What the button for the next step says about the present.
    var stepTitle: String {
        if let step: PracticeStep = session.queuedStep {
            return "Next: \(purpose(of: step))"
        }
        switch session.nextStep {
        case .loop:
            return "Last 2 bars"

        case .practise(let spot):
            return name(of: spot)

        case .faster, .nextSection, .nextSpot, .song, .widen:
            return "Got it at \(tempo)"
        }
    }

    /// What the button for the next step says about what follows.
    var stepDetail: String {
        guard session.queuedStep == nil else {
            return "tap to stay"
        }
        switch session.nextStep {
        case .loop, .practise:
            return "practice now"

        case .faster, .nextSection, .nextSpot, .song, .widen:
            return "on to \(purpose(of: session.nextStep))"
        }
    }

    /// How the loop goes on after a few rounds.
    var automation: String {
        guard session.stage != .song else {
            return session.settings.repeatsSong ? "Song repeats" : "Song once"
        }
        return switch session.settings.automation {
        case .faster:
            "4×, then +\(Tempo.step)%"

        case .next:
            "4×, then next"

        case .off:
            "Loop forever"
        }
    }

    /// Whether the drums play along; while they alternate, whether they play in this round.
    var drums: String {
        switch session.settings.drums {
        case .alternating where session.isPlaying:
            session.round.playsDrums ? "Now with drums" : "Now without drums"

        case .alternating:
            "Drums every other time"

        case .always:
            "Drums on"

        case .never:
            "Drums off"
        }
    }

    /// The name of a stage, as the drummer chooses it.
    func name(of stage: PracticeStage) -> String {
        switch stage {
        case .fill:
            session.spot.map(name) ?? "Fill"

        case .riff:
            "In the riff"

        case .section:
            name(of: session.stage == .song ? playedSection : session.section)

        case .song:
            "Song"
        }
    }

    /// The name of a section; sections with the same name get a number.
    func name(of section: Section) -> String {
        song.name(of: section)
    }

    /// The name of a place, such as `Fill 2`.
    func name(of spot: Spot) -> String {
        switch spot.kind {
        case .fill:
            "Fill \(spot.number)"

        case .loop:
            "Loop \(spot.number)"

        case .transition:
            "Change \(spot.number)"
        }
    }

    /// The notice that says where a bar stands, such as `Verse`, `bar 3 of 8`.
    func notice(forBar index: Int) -> Notice {
        let section: Section = section(ofBar: index)
        let bar: Int = index - section.bars.lowerBound + 1
        return Notice(title: name(of: section), detail: "bar \(bar) of \(section.bars.count)")
    }

    /// The words that say where some bars stand, such as `Verse`, `bars 3 to 6`.
    func notice(forBars bars: ClosedRange<Int>) -> Notice {
        let first: Section = section(ofBar: bars.lowerBound)
        let last: Section = section(ofBar: bars.upperBound)
        let start: Int = bars.lowerBound - first.bars.lowerBound + 1
        let end: Int = bars.upperBound - last.bars.lowerBound + 1
        let detail: String =
            if first.index != last.index {
                "bar \(start) to \(name(of: last)), bar \(end)"
            } else if bars.count == first.bars.count {
                "whole section"
            } else {
                bars.count == 1 ? "bar \(start)" : "bars \(start) to \(end)"
            }
        return Notice(title: name(of: first), detail: detail)
    }

    /// The section that a bar belongs to.
    private func section(ofBar index: Int) -> Section {
        song.sections[song.sectionIndex(at: song.practiceBars[index].range.lowerBound)]
    }

    /// The musical place of a spot, such as `into Chorus`, or its bars if it lies within a section.
    func place(of spot: Spot) -> String {
        spot.kind == .loop ? bars(of: spot) : sectionAfter(spot) ?? bars(of: spot)
    }

    /// The bars of a spot and what follows it, such as `Verse, bar 8, into Chorus`.
    func fullPlace(of spot: Spot) -> String {
        guard spot.kind != .loop, let next: String = sectionAfter(spot) else {
            return bars(of: spot)
        }
        // A change is the line between two sections, so it has no bar of its own.
        let start: String =
            spot.kind == .transition ? "end of \(name(of: song.sections[spot.sectionIndex]))" : bars(of: spot)
        return "\(start), \(next)"
    }

    /// The bars of a spot, such as `Verse, bar 8` or `Verse, bars 2 to 4`.
    private func bars(of spot: Spot) -> String {
        let notice: Notice = notice(forBars: song.practiceBarIndices(of: spot.range))
        return [notice.title, notice.detail].compactMap(\.self).joined(separator: ", ")
    }

    /// The section that starts where a spot ends, such as `into Chorus`, or nothing if none does.
    private func sectionAfter(_ spot: Spot) -> String? {
        let next: Int = spot.sectionIndex + 1
        return spot.leadsToNextSection && next < song.sections.count
            ? "into \(name(of: song.sections[next]))" : nil
    }

    /// The name of the place with an identity.
    private func name(of spot: SpotID) -> String {
        song.spots.first { other in other.id == spot }.map(name) ?? "Fill"
    }

    /// What a step leads to.
    private func purpose(of step: PracticeStep) -> String {
        switch step {
        case .faster(let tempo):
            "\(tempo)%"

        case .loop:
            "the last 2 bars"

        case .nextSection(let index):
            name(of: song.sections[index])

        case .nextSpot(let spot), .practise(let spot):
            name(of: spot)

        case .song:
            "the song"

        case .widen(let stage):
            stage == .riff ? "the riff" : name(of: session.section)
        }
    }
}
