import Foundation
import Observation
import PracticeCore

/// A song that waits to come into the library.
@Observable
final class ImportDraft: Identifiable {
    /// How far the app is with the files.
    enum State {
        case failed(String)
        case reading
        case ready(SongReading)
    }

    /// The files of the song.
    let files: SongFiles
    /// The song of the library that has files with the same name, or nothing if there is none.
    let earlier: EarlierVersion?
    /// The title that the song gets.
    var title: String
    /// Tells whether the files take the place of those in the library, or become a song of their own.
    var replacesEarlier: Bool
    /// How far the app is with the files.
    private(set) var state: State = .reading
    /// What the app heard in a recording, or nothing before it listened to one.
    @ObservationIgnored private var heard: (audio: URL, analysis: RecordingAnalysis)?

    /// The song whose place the files take, or nothing if they become a song of their own.
    var replaced: EarlierVersion? { replacesEarlier ? earlier : nil }

    /// The recording of the song: a MIDI file that comes alone keeps the recording in the library.
    var audio: URL? { files.audio ?? replaced?.audio }

    /// What the app read, or nothing if it is not ready or cannot use the files.
    var reading: SongReading? {
        guard case .ready(let reading) = state else {
            return nil
        }
        return reading
    }

    /// Takes the files of a song.
    ///
    /// - Parameters:
    ///   - files: The files.
    ///   - earlier: The song of the library that has files with the same name, or nothing if there is none.
    init(files: SongFiles, earlier: EarlierVersion?) {
        self.files = files
        self.earlier = earlier
        title = earlier?.title ?? files.name
        replacesEarlier = earlier != nil
    }

    /// Reads the files, or reads the MIDI file again for another drum map or another recording.
    func read(with drumMap: DrumMap) async {
        do {
            let analysis: RecordingAnalysis? = try await listen()
            state = .ready(try await SongReader.read(files.midi, recording: analysis, drumMap: drumMap))
        } catch {
            state = .failed(ErrorWords.text(for: error))
        }
    }

    /// Listens to the recording unless the app has heard it already.
    private func listen() async throws -> RecordingAnalysis? {
        guard let audio: URL else {
            return nil
        }
        if let heard: (audio: URL, analysis: RecordingAnalysis), heard.audio == audio {
            return heard.analysis
        }
        let analysis: RecordingAnalysis = try await .listen(to: audio)
        heard = (audio, analysis)
        return analysis
    }
}
