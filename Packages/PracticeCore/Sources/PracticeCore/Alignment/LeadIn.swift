/// The empty bars that a song can get before its MIDI file.
///
/// They have the first tempo of the file and its first ordinary time signature, because the file tells nothing about
/// the part that it leaves out.
struct LeadIn {
    /// The length of the recording in seconds before a bar line that gets no bar of its own.
    ///
    /// A music program and an audio format both add a little silence at the start of a recording.
    private static let ignoredSeconds: Double = 0.15

    /// The part of a bar that calculating with seconds can add by mistake.
    private static let tolerance: Double = 1e-6

    /// The length in seconds from which the part before the MIDI file belongs to something else than the song.
    private static let longestSeconds: Double = 300

    /// The time signature of the bars.
    let timeSignature: TimeSignature

    /// The tempo of the bars.
    let tempo: TempoChange

    /// The largest length in ticks that leaves room for the MIDI file.
    private let room: Int

    /// Works out the bars for a MIDI file.
    init(of file: Score) {
        let signatures: [TimeSignature] = file.meterChanges.map(\.timeSignature)
        let places: [Position?] = [
            file.notes.last?.position, file.meterChanges.last?.position, file.markers.last?.position,
            file.tempoMap.changes.last?.position
        ]
        timeSignature = signatures.first { signature in !signature.isSingleQuarter } ?? .standard
        tempo = file.tempoMap.changes.first ?? .standard
        room = (places.compactMap(\.self).max() ?? .zero).distance(to: .maximum)
    }

    /// Returns the length in ticks of the whole bars that cover the recording before the given second.
    ///
    /// It is 0 if the recording starts later, or if the part before is too long for a song.
    func length(before second: Double) -> Int {
        let bars: Double = (second - Self.ignoredSeconds) / seconds(for: timeSignature.ticksPerBar)
        let wholeBars: Double = (bars - Self.tolerance).rounded(.up)
        guard second <= Self.longestSeconds, wholeBars > 0 else {
            return 0
        }
        let length: Int = .init(wholeBars) * timeSignature.ticksPerBar
        return length <= room ? length : 0
    }

    /// Returns the number of seconds that the given number of ticks lasts in the bars.
    func seconds(for ticks: Int) -> Double { Double(ticks) * tempo.secondsPerTick }
}
