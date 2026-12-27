import Foundation
import Testing

@testable import ShedLight

/// Checks what the drummer reads about a recording that the app cannot play.
@Suite("Unreadable recording")
struct RecordingErrorTests {
    @Test("[SR-34a996/AK-d4gh] names the formats that the app can read")
    func namesFormats() async throws {
        let folder: WorkFolder = try .init()
        let file: URL = try folder.write([1, 2, 3], to: "Song.wav")

        let error: SoundError? = await #expect(throws: SoundError.self) {
            try await AudioFileReader.check(file)
        }

        let text: String = try #require(error.map(ErrorWords.text))
        #expect(text.contains("WAV, AIFF, MP3 or AAC"))
    }
}
