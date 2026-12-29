/// Where the strokes of a MIDI file lie in the recording of the song.
///
/// A music program starts a MIDI file where the drums start and leaves out what comes before. The song gets empty bars
/// for that part, so the drummer can play it from the start of the recording.
public struct SongPlacement: Hashable, Codable, Sendable {
    /// The placement without a comparison: the strokes and the recording start together.
    public static let unmeasured: Self = .init(
        leadIn: 0,
        audioOffset: 0,
        start: 0,
        source: .unmeasured,
        measuredStart: nil
    )

    private static let millisecondsPerSecond: Double = 1_000

    /// The largest number of bars or beats of one shift.
    private static let largestShift: Int = 10_000

    /// The largest distance in seconds between the starts of the recording and the song that the player supports.
    private static let largestOffset: Double = 86_400

    /// The difference in seconds between two comparisons that found the same place.
    private static let measuringError: Double = 0.01

    /// The largest shift by hand in seconds that corrects the sound of a place instead of choosing another one.
    private static let largestCorrection: Double = 0.1

    /// The difference in seconds that calculating can bring.
    private static let roundingError: Double = 1e-6

    /// The length in ticks of the empty bars before the MIDI file.
    public let leadIn: Int

    /// The second of the recording at which the song starts, with its empty bars.
    ///
    /// It is negative if the recording starts later than the song.
    public let audioOffset: Double

    /// Where the placement comes from.
    public let source: PlacementSource

    /// The second of the recording at which the MIDI file starts.
    let start: Double

    /// The second of the recording at which the last sure comparison found the start of the MIDI file.
    let measuredStart: Double?

    /// The place before the drummer moved the strokes, or nothing if nobody did.
    private(set) var origin: PlacementOrigin?

    /// The number of seconds by which the drummer moved the strokes, or nothing if nobody did.
    ///
    /// It is negative if the strokes come earlier now.
    public var handShift: Double? { origin.map { former in start - former.start } }

    /// Tells whether the drummer or a comparison placed the strokes, so that they have a known place in the recording.
    var isKnown: Bool { measuredStart != nil || source == .byHand || source == .unsure }

    /// Tells whether the drummer looked for the strokes in a recording in which no sure comparison had found them.
    ///
    /// The last measured place then belongs to a former recording or MIDI file. After a small shift, it still counts,
    /// because the drummer took it as right.
    private var isPlacedAnew: Bool {
        origin.map { former in
            former.source != .measured && abs(start - former.start) > Self.largestCorrection
        } ?? false
    }

    /// Reads a placement and refuses one that no song can have.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            leadIn: try container.decode(Int.self, forKey: .leadIn),
            audioOffset: try container.decode(Double.self, forKey: .audioOffset),
            start: try container.decode(Double.self, forKey: .start),
            source: try container.decode(PlacementSource.self, forKey: .source),
            measuredStart: try container.decodeIfPresent(Double.self, forKey: .measuredStart)
        )
        origin = try container.decodeIfPresent(PlacementOrigin.self, forKey: .origin)
        try check(codingPath: decoder.codingPath)
    }

    /// Reads the shift of a recording that an older version stored, and refuses one that no song can have.
    init(oldOffset: Double, codingPath: [any CodingKey]) throws {
        self.init(
            leadIn: 0,
            audioOffset: oldOffset,
            start: oldOffset,
            source: .unmeasured,
            measuredStart: nil
        )
        try check(codingPath: codingPath)
    }

    /// Creates a placement from its parts.
    init(leadIn: Int, audioOffset: Double, start: Double, source: PlacementSource, measuredStart: Double?) {
        self.leadIn = leadIn
        self.audioOffset = audioOffset
        self.start = start
        self.source = source
        self.measuredStart = measuredStart
    }

    /// Creates the placement of a MIDI file that starts at the given second of the recording, or at the nearest one
    /// that the player supports.
    init(startOfStrokes start: Double, in file: Score, source: PlacementSource, measuredStart: Double?) {
        let second: Double = min(max(start, -Self.largestOffset), Self.largestOffset)
        let bars: LeadIn = .init(of: file)
        let length: Int = bars.length(before: second)
        self.init(
            leadIn: length,
            audioOffset: second - bars.seconds(for: length),
            start: second,
            source: source,
            measuredStart: measuredStart
        )
    }

    /// Creates the placement that follows from the comparison of a recording with a song.
    ///
    /// The strokes stay where they are if the comparison did not find them, or if it is not sure and their place was
    /// sure before. If the drummer moved them, they keep their distance to the place that a sure comparison finds,
    /// unless the drummer had to look for their place because a comparison had not found it.
    ///
    /// - Parameters:
    ///   - alignment: The result of the comparison.
    ///   - song: The song that was compared with the recording.
    ///   - last: The placement before; the song can have another one or come from a new MIDI file.
    public init(of alignment: AudioAlignment, for song: Song, after last: Self) {
        let found: Double =
            alignment.offset + LeadIn(of: song.file).seconds(for: song.placement.leadIn)
        let isByHand: Bool = last.source == .byHand
        let wasSure: Bool = isByHand || last.measuredStart != nil
        guard alignment.isFound, alignment.isReliable || !wasSure else {
            // A place that was likely before still is, also if this comparison finds none.
            let doubt: PlacementSource = alignment.isFound || last.source == .unsure ? .unsure : .notFound
            self = last.fitting(song.file, source: isByHand ? .byHand : doubt)
            return
        }
        guard isByHand, !last.isPlacedAnew, let lastFound: Double = last.measuredStart else {
            self.init(
                startOfStrokes: found,
                in: song.file,
                source: alignment.isReliable ? .measured : .unsure,
                measuredStart: alignment.isReliable ? found : nil
            )
            return
        }
        guard abs(found - lastFound) > Self.measuringError else {
            self = last.fitting(song.file, source: .byHand)
            origin = PlacementOrigin(start: lastFound, source: .measured)
            return
        }
        self.init(
            startOfStrokes: last.start + found - lastFound,
            in: song.file,
            source: .byHand,
            measuredStart: found
        )
        origin = PlacementOrigin(start: found, source: .measured)
    }

    /// Returns the number of bars or beats nearest to the given one by which the strokes can move.
    private static func limited(_ count: Int) -> Int { count.clamped(to: -largestShift...largestShift) }

    /// Tells whether the player supports a second of a recording.
    private static func isSupported(_ second: Double) -> Bool { abs(second) <= largestOffset }

    /// Refuses a placement that no song can have.
    private func check(codingPath: [any CodingKey]) throws {
        let seconds: [Double] = [audioOffset, start, measuredStart ?? 0, origin?.start ?? 0]
        guard Position(ticks: leadIn).ticks == leadIn, seconds.allSatisfy(Self.isSupported) else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: codingPath, debugDescription: "No song starts at this place.")
            )
        }
    }

    /// Returns the placement with the strokes of a file at the same second of the recording.
    ///
    /// The empty bars stay as they are if they still fit, because a shift by milliseconds does not change them.
    private func fitting(_ file: Score, source: PlacementSource) -> Self {
        let bars: LeadIn = .init(of: file)
        let isWhole: Bool = leadIn.isMultiple(of: bars.timeSignature.ticksPerBar)
        let fits: Bool = isWhole && abs(audioOffset + bars.seconds(for: leadIn) - start) < Self.roundingError
        var placement: Self =
            fits
            ? .init(
                leadIn: leadIn,
                audioOffset: audioOffset,
                start: start,
                source: source,
                measuredStart: measuredStart
            ) : .init(startOfStrokes: start, in: file, source: source, measuredStart: measuredStart)
        placement.origin = source == .byHand ? origin : nil
        return placement
    }

    /// Tells whether the empty bars cover the recording before the strokes of a file, up to a beat.
    func hasFittingBars(for file: Score) -> Bool {
        let bars: LeadIn = .init(of: file)
        let beat: Double = bars.seconds(for: bars.timeSignature.ticksPerBeat)
        return bars.length(before: start - beat) <= leadIn && leadIn <= bars.length(before: start + beat)
    }

    /// Returns the placement before the drummer moved the strokes, or nothing if nobody did.
    func restored(in file: Score) -> Self? {
        origin.map { former in
            Self(startOfStrokes: former.start, in: file, source: former.source, measuredStart: measuredStart)
        }
    }

    /// Returns the placement with the strokes at another place of the recording.
    ///
    /// It keeps the place before the first shift.
    func moving(_ shift: StrokeShift, in file: Score) -> Self {
        var placement: Self = moved(by: shift, in: file)
        placement.origin = source == .byHand ? origin : PlacementOrigin(start: start, source: source)
        return placement
    }

    /// Returns the placement after a shift, without the place before it.
    ///
    /// A shift by bars or beats gives the song the empty bars that it then needs. A shift by milliseconds leaves them
    /// as they are, so that the music can go on.
    private func moved(by shift: StrokeShift, in file: Score) -> Self {
        let bars: LeadIn = .init(of: file)
        let ticks: Int
        switch shift {
        case .bars(let count):
            ticks = Self.limited(count) * bars.timeSignature.ticksPerBar

        case .beats(let count):
            ticks = Self.limited(count) * bars.timeSignature.ticksPerBeat

        case .milliseconds(let count):
            // The song starts before its MIDI file, so these two are the nearest limits.
            let earliest: Double = -Self.largestOffset - audioOffset
            let latest: Double = Self.largestOffset - start
            let seconds: Double = min(max(Double(count) / Self.millisecondsPerSecond, earliest), latest)
            return Self(
                leadIn: leadIn,
                audioOffset: audioOffset + seconds,
                start: start + seconds,
                source: .byHand,
                measuredStart: measuredStart
            )
        }
        return Self(
            startOfStrokes: start + bars.seconds(for: ticks),
            in: file,
            source: .byHand,
            measuredStart: measuredStart
        )
    }
}
