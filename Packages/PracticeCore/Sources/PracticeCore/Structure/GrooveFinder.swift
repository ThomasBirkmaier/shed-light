/// Finds out which sections of a song share a groove.
struct GrooveFinder {
    /// What makes the groove of a bar: its length, its snare and its kick, or its toms if it has neither.
    private struct Beat: Hashable {
        let length: Int
        let snare: BeatPattern
        let kick: BeatPattern
        let toms: BeatPattern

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
            return min(kickShare, snare.similarity(to: other.snare), toms.similarity(to: other.toms))
        }
    }

    /// The share of sixteenth notes with a kick above which the kick is a carpet.
    private static let carpetShare: Double = 0.7

    /// Two sections share a groove if the bars of each are like bars of the other by more than this share.
    private static let sharedShare: Double = 0.75

    /// The part of a share that can be an error of the arithmetic.
    private static let rounding: Double = 0.000001

    /// The bars of the first section of each groove, with the number of times that each occurs.
    private var models: [[Beat: Int]] = []

    /// Returns the middle length of the given bars.
    private static func usualLength(of beats: [Beat: Int]) -> Int {
        let lengths: [Int] = beats.flatMap { beat, count in Array(repeating: beat.length, count: count) }
            .sorted()
        return lengths.isEmpty ? 0 : lengths[lengths.count.half]
    }

    /// Tells whether the first bars are like bars among the second ones, on average.
    private static func isLike(_ first: [Beat: Int], _ second: [Beat: Int]) -> Bool {
        let sum: Double = first.reduce(0) { sum, entry in
            sum + Double(entry.value)
                * (second.keys.map { beat in beat.similarity(to: entry.key) }.max() ?? 0)
        }
        let average: Double = sum / Double(max(first.values.reduce(0, +), 1))
        // The sum depends a little on the order of a dictionary, which changes from one start of the app to the next.
        return average > Self.sharedShare + Self.rounding
    }

    /// Returns the strokes on some lanes of a bar.
    private static func pattern(
        of notes: ArraySlice<DrumNote>,
        in bar: PracticeBar,
        where isWanted: (DrumLane) -> Bool
    ) -> BeatPattern {
        BeatPattern(notes.filter { note in isWanted(note.instrument.lane) }, from: bar.range.lowerBound)
    }

    /// Returns the groove of a section, given its bars without fills and the strokes in each of them.
    ///
    /// The sections must come in the order of the song.
    mutating func groove(of bars: [(PracticeBar, ArraySlice<DrumNote>)]) -> Groove? {
        var beats: [Beat: Int] = [:]
        for (bar, notes): (PracticeBar, ArraySlice<DrumNote>) in bars
        where notes.contains(where: { note in !note.instrument.lane.isAccentCymbal }) {
            let hasBackbone: Bool = notes.contains { note in
                note.instrument.lane == .snare || note.instrument.lane == .kick
            }
            let beat: Beat = .init(
                length: bar.range.length,
                snare: Self.pattern(of: notes, in: bar) { lane in lane == .snare },
                kick: Self.pattern(of: notes, in: bar) { lane in lane == .kick },
                toms: Self.pattern(of: notes, in: bar) { lane in lane.isTom && !hasBackbone }
            )
            beats[beat, default: 0] += 1
        }
        guard !beats.isEmpty else {
            return nil
        }
        let known: Int? = models.firstIndex { model in
            Self.usualLength(of: model) == Self.usualLength(of: beats)
                && Self.isLike(beats, model) && Self.isLike(model, beats)
        }
        if let known: Int {
            return Groove(index: known)
        }
        models.append(beats)
        return Groove(index: models.count - 1)
    }
}
