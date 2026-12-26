/// The two things that can repeat in a song: the bars that the drummer marked, and the section that the drummer chose.
///
/// A section that is on repeats, else a marking that is on, else nothing but the whole song. Whatever is off stays, so
/// that it can come back. Both keep musical places, because the bars of a song can be counted anew.
struct Loops: Hashable, Codable, Sendable {
    /// The bars that the drummer marked.
    struct Marked: Hashable, Codable, Sendable {
        /// The stretch of the song that the bars cover.
        var range: PositionRange

        /// Tells whether the marking repeats as soon as no section does.
        var isOn: Bool
    }

    /// The section that the drummer chose.
    struct Chosen: Hashable, Codable, Sendable {
        /// The start of the section.
        var start: Position

        /// Tells whether the section repeats.
        var isOn: Bool
    }

    /// The loops of a song that nobody has practised yet.
    static let new: Self = .init()

    /// The marking, or nothing if the drummer has marked no bars yet.
    private(set) var marking: Marked?

    /// The section, or nothing if the drummer has chosen none yet.
    private(set) var section: Chosen?

    /// Tells whether the section was the last of the two that repeated.
    private(set) var isSectionLast: Bool = false

    /// What repeats.
    var stage: PracticeStage {
        if section?.isOn == true {
            .section
        } else if marking?.isOn == true {
            .marking
        } else {
            .song
        }
    }

    private init() {
        // Nothing is marked or chosen.
    }

    /// Repeats a stretch of the song as the marking.
    mutating func mark(_ range: PositionRange) {
        marking = Marked(range: range, isOn: true)
        repeatMarking()
    }

    /// Repeats the marking again.
    mutating func repeatMarking() {
        marking?.isOn = true
        section?.isOn = false
        isSectionLast = false
    }

    /// Repeats the section with the given start; a marking that is on waits.
    mutating func repeatSection(at start: Position) {
        section = Chosen(start: start, isOn: true)
        isSectionLast = true
    }

    /// Repeats the section that the drummer chose last again; a marking that is on waits.
    mutating func repeatSection() {
        section?.isOn = true
        isSectionLast = true
    }

    /// Lets the marking no longer wait.
    mutating func releaseMarking() { marking?.isOn = false }

    /// Releases what repeats; the marking repeats after a section if it is on.
    mutating func release() {
        if section?.isOn == true, marking?.isOn == true {
            repeatMarking()
        } else {
            releaseAll()
        }
    }

    /// Lets nothing but the whole song play.
    mutating func releaseAll() {
        section?.isOn = false
        releaseMarking()
    }

    /// Returns the loops at other places; those without a new place are gone.
    func moved(
        rangesBy newRange: (PositionRange) -> PositionRange?,
        startsBy newStart: (Position) -> Position?
    ) -> Self {
        var loops: Self = self
        loops.marking = marking.flatMap { marked in
            newRange(marked.range).map { range in Marked(range: range, isOn: marked.isOn) }
        }
        loops.section = section.flatMap { chosen in
            newStart(chosen.start).map { start in Chosen(start: start, isOn: chosen.isOn) }
        }
        return loops
    }

    /// Returns the loops for a song whose sections start elsewhere or that ends at another place.
    ///
    /// If the chosen section starts no more, the one that has its start takes its place.
    func settled(in song: Song) -> Self {
        guard let chosen: Chosen = section else {
            return self
        }
        var loops: Self = self
        let start: Position = song.sections[song.sectionIndex(at: chosen.start)].range.lowerBound
        loops.section = chosen.start < song.end ? Chosen(start: start, isOn: chosen.isOn) : nil
        return loops
    }
}
