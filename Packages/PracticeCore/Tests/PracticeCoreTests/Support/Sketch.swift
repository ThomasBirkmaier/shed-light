@testable import PracticeCore

/// A song written down bar by bar, with one character for each sixteenth note.
///
/// `X` is a loud stroke, `x` a softer one, `g` a ghost note and `-` a rest. The number of characters gives the
/// bar its time signature in quarter notes.
struct Sketch {
    /// The strokes of a bar, line by line.
    typealias Bar = [DrumInstrument: String]

    /// The strength of each character that is a stroke.
    private static let velocities: [Character: UInt8] = ["X": loud, "g": ghostly, "x": soft]

    private static let loud: UInt8 = 100

    private static let soft: UInt8 = 70

    private static let ghostly: UInt8 = 30

    private static let sixteenthsPerQuarter: Int = 4

    private static let standardTempo: Int = 120

    private static let microsecondsPerMinute: Int = 60_000_000

    /// The bars in their order.
    var bars: [Bar]

    /// The names of the markers, by the index of the bar at whose start they lie.
    var markers: [Int: String] = [:]

    /// The tempos in quarter notes per minute, by the index of the bar from which they hold.
    var tempos: [Int: Int] = [0: standardTempo]

    /// The number of ticks by which the strokes of a bar come late, by the index of the bar; early ones have a minus.
    var delays: [Int: Int] = [:]

    /// The number of sixteenth notes before each bar, and at the end the number in the whole song.
    private var barStarts: [Int] {
        bars.reduce(into: [0]) { starts, bar in starts.append((starts.last ?? 0) + Self.length(of: bar)) }
    }

    /// The score of the song.
    var score: Score {
        Score(
            notes: notes,
            tempoChanges: tempos.map { bar, tempo in
                TempoChange(
                    position: start(ofBar: bar),
                    microsecondsPerQuarter: Self.microsecondsPerMinute / tempo
                )
            },
            meterChanges: meterChanges,
            markers: markers.map { bar, name in Marker(position: start(ofBar: bar), name: name) },
            source: .unknown
        )
    }

    /// The song without a recording and without changes of the drummer.
    var song: Song { Song(score: score, audioDuration: nil, edits: .unchanged) }

    /// The strokes of all bars.
    private var notes: [DrumNote] {
        bars.enumerated().flatMap { index, bar in
            let start = start(ofBar: index).advanced(by: delays[index] ?? 0)
            return bar.flatMap { instrument, line in
                line.enumerated().compactMap { offset, character in
                    Self.velocities[character].map { velocity in
                        DrumNote(
                            position: start.advanced(by: offset * Position.ticksPerSixteenth),
                            instrument: instrument,
                            velocity: velocity
                        )
                    }
                }
            }
        }
    }

    /// The time signature of each bar that has another length than the one before.
    private var meterChanges: [MeterChange] {
        let lengths: [Int] = bars.map(Self.length)
        return lengths.indices
            .filter { index in index == 0 || lengths[index] != lengths[index - 1] }
            .map { index in
                MeterChange(
                    position: start(ofBar: index),
                    timeSignature: TimeSignature(quarters: lengths[index] / Self.sixteenthsPerQuarter)
                )
            }
    }

    /// Returns the number of sixteenth notes in a bar.
    private static func length(of bar: Bar) -> Int { bar.values.map(\.count).max() ?? 0 }

    /// Returns the song whose MIDI file a sure comparison found at the given second of the recording.
    func song(startingAt second: Double) -> Song {
        let found = AudioAlignment(offset: second, isFound: true, isReliable: true)
        let placement = SongPlacement(of: found, for: song)
        return Song(file: score, placement: placement, audioDuration: nil, edits: .unchanged)
    }

    /// Returns the same music behind some bars at its first tempo.
    func behind(_ intro: [Bar]) -> Self {
        Self(
            bars: intro + bars,
            markers: Dictionary(uniqueKeysWithValues: markers.map { bar, name in (bar + intro.count, name) }),
            tempos: tempos.reduce(into: tempos.filter { bar, _ in bar == 0 }) { all, change in
                all[change.key + intro.count] = change.value
            }
        )
    }

    /// Returns the start of the bar with the given index, or the end of the song after the last one.
    func start(ofBar index: Int) -> Position {
        Position(ticks: barStarts[index] * Position.ticksPerSixteenth)
    }
}
