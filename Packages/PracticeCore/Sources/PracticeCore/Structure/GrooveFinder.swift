/// Finds out which sections of a song share a groove.
struct GrooveFinder {
    /// What makes the groove of a bar: its length, its snare and its kick.
    private struct Beat: Hashable {
        let length: Int
        let snare: BeatPattern
        let kick: BeatPattern

        /// Tells whether the kick plays on nearly every sixteenth note.
        var isKickCarpet: Bool {
            Double(kick.count * Position.ticksPerSixteenth) > Double(length)
                * GrooveFinder.carpetShare
        }

        /// Returns how much two bars are alike, from 0 to 1.
        func similarity(to other: Self) -> Double {
            guard length == other.length else {
                return 0
            }
            let kickShare: Double =
                isKickCarpet && other.isKickCarpet ? 1 : kick.similarity(to: other.kick)
            return min(kickShare, snare.similarity(to: other.snare))
        }
    }

    /// The share of sixteenth notes with a kick above which the kick is a carpet.
    private static let carpetShare: Double = 0.7

    /// Two sections share a groove if the bars of each are like bars of the other by more than this share.
    private static let sharedShare: Double = 0.75

    /// The bars of the first section of each groove, with the number of times that each occurs.
    private var models: [[Beat: Int]] = []

    /// Returns the middle length of the given bars.
    private static func usualLength(of beats: [Beat: Int]) -> Int {
        let lengths: [Int] = beats.flatMap { beat, count in Array(repeating: beat.length, count: count) }
            .sorted()
        return lengths.isEmpty ? 0 : lengths[lengths.count.half]
    }

    /// Returns how much the first bars are like bars among the second ones, on average.
    private static func resemblance(of first: [Beat: Int], to second: [Beat: Int]) -> Double {
        let sum: Double = first.reduce(0) { sum, entry in
            sum + Double(entry.value)
                * (second.keys.map { beat in beat.similarity(to: entry.key) }.max() ?? 0)
        }
        return sum / Double(max(first.values.reduce(0, +), 1))
    }

    /// Returns the groove of a section, given its bars without fills and the strokes in each of them.
    ///
    /// The sections must come in the order of the song.
    mutating func groove(of bars: [(PracticeBar, ArraySlice<DrumNote>)]) -> Groove? {
        var beats: [Beat: Int] = [:]
        for (bar, notes): (PracticeBar, ArraySlice<DrumNote>) in bars
        where notes.contains(where: { note in !note.instrument.lane.isAccentCymbal }) {
            let start: Position = bar.range.lowerBound
            let beat: Beat = .init(
                length: bar.range.length,
                snare: BeatPattern(notes.filter { note in note.instrument.lane == .snare }, from: start),
                kick: BeatPattern(notes.filter { note in note.instrument.lane == .kick }, from: start)
            )
            beats[beat, default: 0] += 1
        }
        guard !beats.isEmpty else {
            return nil
        }
        let known: Int? = models.firstIndex { model in
            Self.usualLength(of: model) == Self.usualLength(of: beats)
                && Self.resemblance(of: beats, to: model) > Self.sharedShare
                && Self.resemblance(of: model, to: beats) > Self.sharedShare
        }
        if let known: Int {
            return Groove(index: known)
        }
        models.append(beats)
        return Groove(index: models.count - 1)
    }
}
