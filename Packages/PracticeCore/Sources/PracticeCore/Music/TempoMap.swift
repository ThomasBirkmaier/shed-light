/// Translates between places in a song and seconds at its original tempo.
///
/// Practising slower does not change the map: the same seconds only pass more slowly.
public struct TempoMap: Hashable, Sendable {
    /// The tempo changes in the order of their positions; the first one is at the start of the song.
    public let changes: [TempoChange]

    /// The second at which each tempo change happens.
    private let startSeconds: [Double]

    /// Creates the map from tempo changes in any order.
    ///
    /// The last of several changes at one place holds, and the standard tempo holds before the first one.
    public init(changes: [TempoChange]) {
        var ordered: [TempoChange] = [.standard]
        for change: TempoChange in changes.stablySorted(by: \.position) {
            if ordered.last?.position == change.position {
                ordered.removeLast()
            }
            if ordered.last?.microsecondsPerQuarter != change.microsecondsPerQuarter {
                ordered.append(change)
            }
        }
        var seconds: [Double] = [0]
        for (earlier, later): (TempoChange, TempoChange) in zip(ordered, ordered.dropFirst()) {
            let length: Double =
                Double(earlier.position.distance(to: later.position)) * earlier.secondsPerTick
            seconds.append((seconds.last ?? 0) + length)
        }
        self.changes = ordered
        startSeconds = seconds
    }

    /// Returns the second at which the song reaches the given place at its original tempo.
    public func seconds(at position: Position) -> Double {
        let index: Int = changes.lastIndex(atOrBefore: position, by: \.position)
        let change: TempoChange = changes[index]
        return startSeconds[index] + Double(change.position.distance(to: position))
            * change.secondsPerTick
    }

    /// Returns the place that the song reaches at the given second at its original tempo.
    public func position(atSeconds seconds: Double) -> Position {
        guard seconds > 0 else {
            return .zero
        }
        let index: Int = startSeconds.lastIndex(atOrBefore: seconds, by: \.self)
        let change: TempoChange = changes[index]
        let ticks: Double = ((seconds - startSeconds[index]) / change.secondsPerTick).rounded()
        guard ticks < Double(Position.maximum.ticks) else {
            return .maximum
        }
        return change.position.advanced(by: Int(ticks))
    }

    /// Returns the number of quarter notes per minute at the given place.
    public func beatsPerMinute(at position: Position) -> Double {
        changes[changes.lastIndex(atOrBefore: position, by: \.position)].beatsPerMinute
    }
}
