/// A change of the MIDI file of a song.
///
/// The new file has the strokes at the same places of the recording as the former one, so the changes and the
/// loops of the drummer stay with the recording.
struct FileChange {
    /// The song of the new file.
    private let song: Song

    /// The length in ticks by which the strokes come later in the song; it is negative if they come earlier.
    private let delay: Int

    /// Tells whether the song started with empty bars before.
    private let hadEmptyBars: Bool

    /// Compares two songs whose strokes are known.
    ///
    /// If the recording is new as well, its seconds can mean other places than before, such as in another tempo. So the
    /// strokes decide whether they keep their distance to the start of the file or their second in the recording.
    init(from last: Song, to song: Song) {
        self.song = song
        hadEmptyBars = last.placement.leadIn > 0
        let candidates: [Int] = [
            Self(from: last.placement, to: song).delay,
            song.placement.leadIn - last.placement.leadIn
        ]
        let new: Set<Position> = .init(song.notes.map(\.position))
        let old: Set<Position> = .init(last.notes.map(\.position))
        let matches: [Int] = candidates.map { delay in
            old.count { position in new.contains(position.advanced(by: delay)) }
        }
        delay = matches[1] > matches[0] ? candidates[1] : candidates[0]
    }

    /// Compares the place of the former file with the song of the new one.
    init(from last: SongPlacement, to song: Song) {
        self.song = song
        delay = Self.ticks(at: last.start, in: song) - last.leadIn
        hadEmptyBars = last.leadIn > 0
    }

    /// Returns the place in a song, counted in ticks, at which a former file started at a second of the recording.
    ///
    /// A file starts with a bar, and a new file that starts earlier has this bar as well, whatever tempo it has. Before
    /// the new file, only the beats are sure, because a former file can have started with a shorter bar.
    private static func ticks(at second: Double, in song: Song) -> Int {
        let placement: SongPlacement = song.placement
        guard second < placement.start else {
            let place: Position = song.tempoMap.position(atSeconds: second - placement.audioOffset)
            return song.nearestBarLine(to: place).ticks
        }
        let bars: LeadIn = .init(of: song.file)
        let beat: Int = bars.timeSignature.ticksPerBeat
        let beats: Double = (placement.start - second) / bars.seconds(for: beat)
        return placement.leadIn - Int(beats.rounded()) * beat
    }

    /// Returns the changes of the drummer in the song of the new file; those before the song are gone.
    func kept(_ edits: SongEdits) -> SongEdits { edits.moved(spotsTo: kept, markersTo: keptBarLine) }

    /// Returns what repeats in the song of the new file, as far as the song does not start after it.
    func kept(_ loops: Loops) -> Loops {
        loops.moved(
            rangesBy: { range in
                let start: Position = keptBarLine(range.lowerBound) ?? .zero
                return keptBarLine(range.upperBound).flatMap { end in start < end ? start..<end : nil }
            },
            startsBy: keptBarLine
        )
    }

    /// Returns where a place of the recording lies now, or nothing if the song starts after it.
    ///
    /// Empty bars at the start of the song stay there.
    func kept(_ position: Position) -> Position? {
        let ticks: Int = position == .zero && hadEmptyBars ? 0 : position.ticks + delay
        return ticks < 0 ? nil : Position(ticks: ticks)
    }

    /// Returns where a bar line lies now, or nothing if the song starts after it.
    ///
    /// If the new file has another tempo, the two songs can differ by a part of a bar.
    private func keptBarLine(_ position: Position) -> Position? {
        kept(position).map { place in place < song.end ? song.nearestBarLine(to: place) : place }
    }
}
