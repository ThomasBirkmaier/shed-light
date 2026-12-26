/// How the notes of a song lie against its recording, and the moment that the drummer looks at.
struct MatchScene: Equatable {
    /// The start of a song that begins with its recording.
    static let start: Self = .init(place: 0, offset: 0)

    /// The moment in seconds from the start of the song.
    let place: Double
    /// The second of the recording at which the song starts.
    let offset: Double
}
