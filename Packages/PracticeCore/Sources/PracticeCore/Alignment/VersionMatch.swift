/// The strokes of two versions of a song, which tell by how much the new version has the same music later.
struct VersionMatch {
    /// A stroke on an instrument at a place of the song, whatever its strength.
    private struct Stroke: Hashable {
        /// The number of ticks from the start of the song.
        let ticks: Int

        /// The instrument.
        let instrument: DrumInstrument
    }

    /// The share of the strokes that two versions have in common if they have the same music at a place.
    private static let sameShare: Double = 0.9

    /// The largest number of bars that a new version can have more or less at its start.
    private static let mostBars: Int = 100

    /// The strokes of the former and of the new version.
    private let old: Set<Stroke>
    private let new: Set<Stroke>

    /// The starts in ticks of the bars with the first strokes of the former and of the new version.
    private let oldStart: Int
    private let newStart: Int

    /// The lengths in ticks by which the music comes later if the new version has more or fewer bars at its start, the
    /// smallest change first.
    private let barDelays: [Int]

    /// The number of strokes that the shorter version has.
    private var fewest: Int { min(old.count, new.count) }

    /// Compares two versions.
    init(from last: Song, to song: Song) {
        old = Self.strokes(of: last)
        new = Self.strokes(of: song)
        let oldLines: [Int] = Self.barLines(of: last)
        let newLines: [Int] = Self.barLines(of: song)
        let oldFirst: Int = oldLines.first ?? 0
        let newFirst: Int = newLines.first ?? 0
        oldStart = oldFirst
        newStart = newFirst
        let later: [Int] = newLines.map { line in line - oldFirst }
        let earlier: [Int] = oldLines.map { line in newFirst - line }
        barDelays = (later + earlier).stablySorted(by: \.magnitude)
    }

    /// Returns the strokes of a song.
    private static func strokes(of song: Song) -> Set<Stroke> {
        Set(song.notes.map { note in Stroke(ticks: note.position.ticks, instrument: note.instrument) })
    }

    /// Returns where the bars start, from the one with the first stroke on.
    private static func barLines(of song: Song) -> [Int] {
        let first: Position = song.notes.first?.position ?? .zero
        return song.bars.filter { bar in first < bar.range.upperBound }
            .prefix(mostBars + 1)
            .map(\.range.lowerBound.ticks)
    }

    /// Returns the length in ticks by which the strokes come later.
    ///
    /// It is the likeliest of the given ones, of which the first counts most. If none of them brings the strokes
    /// together, the song itself can have got other bars at its start.
    func delay(among likely: [Int]) -> Int {
        let best: Int = mostCommon(of: likely)
        guard !isSame(best) else {
            return best
        }
        let other: Int = mostCommon(of: barDelays)
        return isSameBehindStart(other) ? other : best
    }

    /// Returns the first of the lengths that bring the most strokes together.
    private func mostCommon(of delays: [Int]) -> Int {
        let counts: [Int] = delays.map(commonCount)
        return counts.max().flatMap(counts.firstIndex).map { index in delays[index] } ?? 0
    }

    /// Tells whether the versions have the same music if it comes later by this length.
    private func isSame(_ delay: Int) -> Bool {
        Double(commonCount(delay)) >= Double(fewest) * Self.sameShare
    }

    /// Tells whether the versions differ only in the bars at their start if the music comes later by this length.
    ///
    /// The beat of a short version can come somewhere in a longer one by chance, so the rest must agree in both.
    private func isSameBehindStart(_ delay: Int) -> Bool {
        let oldCount: Int = old.count { stroke in stroke.ticks + delay >= newStart }
        let newCount: Int = new.count { stroke in stroke.ticks - delay >= oldStart }
        return Double(commonCount(delay)) >= Double(max(oldCount, newCount)) * Self.sameShare
    }

    /// Returns the number of strokes that both versions have if the music comes later by this length.
    private func commonCount(_ delay: Int) -> Int {
        old.count { stroke in
            new.contains(Stroke(ticks: stroke.ticks + delay, instrument: stroke.instrument))
        }
    }
}
