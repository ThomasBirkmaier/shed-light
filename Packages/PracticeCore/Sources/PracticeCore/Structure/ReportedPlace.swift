/// A place in a song as a music program shows it.
public struct ReportedPlace: Hashable, Sendable {
    /// The number of the bar in the MIDI file, counted from 1.
    public let bar: Int

    /// The number of the beat in that bar, counted from 1.
    public let beat: Int

    /// The distance from that beat in ticks.
    public let ticksAfterBeat: Int

    /// Creates the description of a place in the given song.
    init(of position: Position, in song: Song) {
        let holder: Bar = song.bars[song.bars.lastIndex(atOrBefore: position, by: \.range.lowerBound)]
        let offset: Int = holder.range.lowerBound.distance(to: position)
        bar = holder.number
        beat = offset / holder.timeSignature.ticksPerBeat + 1
        ticksAfterBeat = offset % holder.timeSignature.ticksPerBeat
    }
}
