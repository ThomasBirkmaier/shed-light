import Foundation
import PracticeCore

/// The song that comes with the app, so that a drummer can try everything before the first import.
enum DemoSong {
    /// A stretch of the song with a marker at its start.
    private struct Part {
        /// The name of the marker.
        let name: String
        /// The bars of the part.
        let bars: [DemoBar]
    }

    /// The title of the song.
    static let title: String = "Shed Warm-Up"

    /// The song: a verse, a chorus that comes twice, and a loud part between them.
    static let score: Score = makeScore(of: [
        Part(name: "Intro", bars: [.rideStart, .ride, .ride, .tomFill]),
        Part(
            name: "Verse",
            bars: [.crashStart, .verse, .verse, .verseTurn, .verse, .verse, .verse, .roundFill]
        ),
        Part(
            name: "Chorus",
            bars: [.chorus, .chorusTurn, .chorus, .snareFill, .chorus, .chorusTurn, .chorus, .longFill]
        ),
        Part(name: "Break", bars: [.quiet, .quiet, .quiet, .count]),
        Part(name: "Storm", bars: [.storm, .storm, .storm, .stormTurn, .storm, .storm, .storm, .fastFill]),
        Part(
            name: "Chorus",
            bars: [.chorus, .chorusTurn, .chorus, .snareFill, .chorus, .chorusTurn, .chorus, .roundFill]
        ),
        Part(name: "Outro", bars: [.rideStart, .ride, .ride, .ending])
    ])

    /// The band of the song, which leaves the drums to the drummer.
    ///
    /// A program computed every sound of it, so nobody else has rights in it. It plays along with exactly these notes,
    /// so other notes need another band. If the file is missing, only the click plays.
    static var recordings: RecordingFiles {
        RecordingFiles(band: Bundle.main.url(forResource: title, withExtension: "m4a"), drums: nil)
    }

    /// Puts the parts one after the other.
    private static func makeScore(of parts: [Part]) -> Score {
        var notes: [DrumNote] = []
        var markers: [Marker] = []
        var tempoChanges: [TempoChange] = [
            TempoChange(position: .zero, microsecondsPerQuarter: DemoBar.calmTempo)
        ]
        var meterChanges: [MeterChange] = []
        var start: Position = .zero
        for part: Part in parts {
            markers.append(Marker(position: start, name: part.name))
            tempoChanges.append(
                TempoChange(
                    position: start,
                    microsecondsPerQuarter: part.name == "Storm" ? DemoBar.stormTempo : DemoBar.calmTempo
                )
            )
            for bar: DemoBar in part.bars {
                notes += bar.notes(from: start)
                meterChanges += [bar.timeSignature].compactMap(\.self).map { signature in
                    MeterChange(position: start, timeSignature: signature)
                }
                start = start.advanced(by: DemoBar.length)
            }
        }
        return Score(
            notes: notes,
            tempoChanges: tempoChanges,
            meterChanges: meterChanges,
            markers: markers,
            source: .unknown
        )
    }
}
