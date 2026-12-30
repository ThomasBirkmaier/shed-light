import PracticeCore

/// The words that the practice screen shows for the state of a session.
struct PracticeWording {
    /// The state of practicing.
    let session: PracticeSession

    /// The song that the drummer practices.
    private var song: Song { session.song }

    /// The section that plays.
    private var playedSection: Section { song.sections[song.sectionIndex(at: session.position)] }

    /// What the song does, such as `Playing, Verse, bar 3`.
    var playback: String { "\(session.isPlaying ? "Playing" : "Stopped"), \(place)" }

    /// The chosen tempo, such as `120 BPM`.
    var tempo: String { "\(session.beatsPerMinute) BPM" }

    /// What the drummer practices in a few words, such as `Loop: Fill 2, 120 BPM`.
    var summary: String {
        "\(session.stage == .song ? sectionName : "Loop: \(target)"), \(tempo)"
    }

    /// Tells whether the song plays at its original tempo.
    var isOriginalTempo: Bool { session.tempoRatio == 1 }

    /// The original tempo, such as `Original 160`, or only the word if the song plays at that tempo.
    var originalTempo: String {
        isOriginalTempo ? "Original" : "Original \(session.originalBeatsPerMinute)"
    }

    /// The name of the chosen section, or in the whole song of the one that plays.
    var sectionName: String {
        song.name(of: session.stage == .song ? playedSection : session.section)
    }

    /// What the drummer practices, for VoiceOver.
    var target: String {
        switch session.stage {
        case .marking:
            name(ofBars: session.loopBars)

        case .section:
            sectionName

        case .song:
            "Whole song"
        }
    }

    /// Where the song stands, in one sentence for VoiceOver.
    var place: String {
        "\(song.name(of: playedSection)), bar \(song.barNumber(at: session.position)) of \(playedSection.bars.count)"
    }

    /// What a drummer who uses VoiceOver can do with the small picture of the song.
    var lineHint: String {
        let action: String = session.stage == .section ? "stop looping" : "loop"
        return "Swipe up or down to go to another section. Double-tap to \(action) this section."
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
