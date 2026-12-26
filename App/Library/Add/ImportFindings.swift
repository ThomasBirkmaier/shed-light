import Foundation
import PracticeCore

/// What the app tells a drummer about the files of a song, so that the drummer can compare it with the source.
struct ImportFindings {
    /// One line of the list.
    struct Finding: Identifiable {
        /// The words.
        let text: String
        /// Tells whether everything is as expected; otherwise the drummer should have a look.
        let isFine: Bool

        /// The words tell a finding from the others.
        var id: String { text }
    }

    /// The shortest distance that the drummer reads, in seconds.
    private static let shortestDistance: Double = 0.01
    /// The number of digits behind the point of such a distance.
    private static let distanceDigits: Int = 2

    /// The lines from top to bottom.
    let list: [Finding]

    /// Describes a song.
    init(_ reading: SongReading) {
        let report: ImportReport = .init(of: reading.song)
        list =
            Self.facts(report).map { text in Finding(text: text, isFine: true) }
            + [reading.alignment.map(Self.finding(for:))].compactMap(\.self)
            + report.hints.compactMap(Self.words(for:)).map { text in Finding(text: text, isFine: false) }
    }

    /// Returns what the MIDI file holds.
    private static func facts(_ report: ImportReport) -> [String] {
        let firstStroke: String? = report.firstStroke.map { place in
            let isLate: Bool = place.ticksAfterBeat > 0
            return "The first stroke is on beat \(place.beat) of bar \(place.bar)"
                + (isLate ? ", a little late. " : ". ") + "Does your music program say the same?"
        }
        let parts: String =
            report.partCount > 1 ? " from \(report.drumPartCount) of \(report.partCount) tracks" : ""
        let slowest: Int = .init(report.beatsPerMinute.lowerBound.rounded())
        let fastest: Int = .init(report.beatsPerMinute.upperBound.rounded())
        let signatures: String = report.timeSignatures
            .map { signature in "\(signature.beats)/\(signature.noteValue)" }
            .formatted(.list(type: .and))
        let bars: String =
            report.barCount == report.practiceBarCount
            ? "\(report.barCount) bars in \(signatures)"
            : """
            \(report.practiceBarCount) bars in \(signatures); the MIDI file counts \(report.barCount), \
            because it writes single beats as bars
            """
        return [
            firstStroke,
            report.strokeCount.counting("stroke") + parts,
            bars,
            slowest == fastest
                ? "\(slowest) BPM all the way"
                : "\(report.tempoCount) tempos from \(slowest) to \(fastest) BPM",
            report.sectionCount > 1 ? "\(report.sectionCount) sections from the markers" : nil,
            report.fillCount > 0 ? "\(report.fillCount.counting("fill")) to practice" : nil
        ]
        .compactMap(\.self)
    }

    /// Describes where the MIDI file starts in the recording.
    private static func finding(for alignment: AudioAlignment) -> Finding {
        guard alignment.isReliable else {
            return Finding(
                text: "The app is not sure where the MIDI file starts in the audio. Please listen.",
                isFine: false
            )
        }
        let distance: Double = abs(alignment.offset)
        guard distance >= shortestDistance else {
            return Finding(text: "The audio and the MIDI file start together", isFine: true)
        }
        let seconds: String = distance.formatted(.number.precision(.fractionLength(distanceDigits)))
        let text: String =
            alignment.offset > 0
            ? "The MIDI file starts \(seconds) seconds into the audio"
            : "The audio starts \(seconds) seconds into the MIDI file"
        return Finding(text: text, isFine: true)
    }

    /// Describes something that a drummer should look at, or returns nothing for what the screen shows in another way.
    private static func words(for hint: ImportReport.Hint) -> String? {
        switch hint {
        case .assumedTempo:
            "The MIDI file names no tempo at its start, so the song starts with 120 BPM"

        case .assumedTimeSignature:
            "The MIDI file names no time signature at its start, so the song starts in 4/4"

        case .cutBars(let numbers):
            "A new time signature cuts these bars short: \(numbers.map(String.init).formatted(.list(type: .and)))"

        case .ignoredMarkers(let count):
            "\(count.counting("marker")) behind the end of the song do not count"

        case .noFills:
            "The app finds no fills; you can mark your own loops"

        case .noMarkers:
            "The MIDI file has no markers, so the song is a single section"

        case .unknownKeys:
            nil
        }
    }
}
