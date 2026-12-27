import PracticeCore

@testable import ShedLight

/// The course of one round in seconds from its start.
struct RoundTimeline {
    /// The round.
    let round: Round
    /// The stretches of the song from the place at which the round starts.
    let stretches: [PositionRange]
    /// The tempo of the song at every place.
    let tempoMap: TempoMap

    /// How many seconds of the song pass in one second.
    var rate: Double { round.tempoRatio }

    /// The number of beats of the count-in.
    private let countInBeats: Int
    /// The length of one beat of the count-in in seconds.
    let countInBeat: Double

    /// The length of the count-in in seconds.
    var countInDuration: Double { countInBeat * Double(countInBeats) }

    /// The length of the whole round in seconds.
    var duration: Double {
        let music: Double = stretches.map(seconds).reduce(0, +)
        return countInDuration + music / rate
    }

    /// Describes the course of a round in a song.
    ///
    /// - Parameters:
    ///   - round: The round.
    ///   - song: The song.
    ///   - place: The place in the round to which the player moves without a count-in, or nothing for its start.
    init(round: Round, song: Song, movingTo place: Position?) {
        self.round = round
        tempoMap = song.tempoMap
        countInBeats = place == nil ? round.countInBeats : 0
        let start: Position = place ?? round.start
        stretches = round.ranges.filter { range in range.upperBound > start }.map { range in
            max(range.lowerBound, start)..<range.upperBound
        }
        let beat: Position = start.advanced(
            by: song.practiceBars[song.practiceBarIndex(at: start)].timeSignature.ticksPerBeat
        )
        countInBeat =
            (tempoMap.seconds(at: beat) - tempoMap.seconds(at: start)) / round.tempoRatio
    }

    /// Returns the beat of the count-in at a time after the start, or nothing after the count-in.
    func countIn(at time: Double) -> CountIn? {
        guard time < countInDuration else {
            return nil
        }
        let beat: Int = min(Int(max(time, 0) / countInBeat) + 1, countInBeats)
        return CountIn(beat: beat, beatCount: countInBeats)
    }

    /// Returns the place of the song at a time after the start; during the count-in it is the first one.
    func position(at time: Double) -> Position {
        var rest: Double = max(time - countInDuration, 0) * rate
        for range: PositionRange in stretches {
            let length: Double = seconds(of: range)
            if rest < length {
                return tempoMap.position(atSeconds: tempoMap.seconds(at: range.lowerBound) + rest)
            }
            rest -= length
        }
        return stretches.last?.upperBound ?? .zero
    }

    /// Returns the time after the start at which the round reaches a place that it plays.
    func time(of position: Position) -> Double {
        var passed: Double = 0
        for range: PositionRange in stretches {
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
