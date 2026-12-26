import Foundation
import PracticeCore

/// The course of one round in seconds from its start.
struct RoundTimeline {
    /// The number of percent in the original tempo.
    private static let fullTempo: Double = 100

    /// The round.
    let round: Round
    /// The tempo of the song at every place.
    let tempoMap: TempoMap

    /// How many seconds of the song pass in one second.
    var rate: Double { Double(round.tempo) / Self.fullTempo }

    /// The length of one beat of the count-in in seconds.
    let countInBeat: Double

    /// The length of the count-in in seconds.
    var countInDuration: Double { countInBeat * Double(round.countInBeats) }

    /// The length of the whole round in seconds.
    var duration: Double {
        let music: Double = round.ranges.map(seconds).reduce(0, +)
        return countInDuration + music / rate
    }

    /// Describes the course of a round in a song.
    init(round: Round, song: Song) {
        self.round = round
        tempoMap = song.tempoMap
        let start: Position = round.ranges.first?.lowerBound ?? .zero
        let beat: Position = start.advanced(
            by: song.practiceBars[song.practiceBarIndex(at: start)].timeSignature.ticksPerBeat
        )
        countInBeat =
            (tempoMap.seconds(at: beat) - tempoMap.seconds(at: start)) * Self.fullTempo / Double(round.tempo)
    }

    /// Returns the beat of the count-in at a time after the start, or nothing after the count-in.
    func countIn(at time: Double) -> CountIn? {
        guard time < countInDuration else {
            return nil
        }
        let beat: Int = min(Int(max(time, 0) / countInBeat) + 1, round.countInBeats)
        return CountIn(beat: beat, beatCount: round.countInBeats)
    }

    /// Returns the place of the song at a time after the start; during the count-in it is the first one.
    func position(at time: Double) -> Position {
        var rest: Double = max(time - countInDuration, 0) * rate
        for range: PositionRange in round.ranges {
            let length: Double = seconds(of: range)
            if rest < length {
                return tempoMap.position(atSeconds: tempoMap.seconds(at: range.lowerBound) + rest)
            }
            rest -= length
        }
        return round.ranges.last?.upperBound ?? .zero
    }

    /// Returns the time after the start at which the round reaches a place that it plays.
    func time(of position: Position) -> Double {
        var passed: Double = 0
        for range: PositionRange in round.ranges {
            if range.contains(position) {
                passed += tempoMap.seconds(at: position) - tempoMap.seconds(at: range.lowerBound)
                break
            }
            passed += seconds(of: range)
        }
        return countInDuration + passed / rate
    }

    /// Returns the length of a stretch of the song in seconds at its original tempo.
    private func seconds(of range: PositionRange) -> Double {
        tempoMap.seconds(at: range.upperBound) - tempoMap.seconds(at: range.lowerBound)
    }
}
