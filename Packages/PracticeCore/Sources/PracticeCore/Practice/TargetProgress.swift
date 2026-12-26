/// How far the drummer has come with a target, in percent of the original tempo.
public struct TargetProgress: Hashable, Codable, Sendable {
    /// The tempo at which the target plays next, or nothing if it was never chosen.
    public let tempo: Int?

    /// The highest tempo that the drummer confirmed, or nothing if there is none.
    public let best: Int?

    /// Creates a progress.
    init(tempo: Int?, best: Int?) {
        self.tempo = tempo
        self.best = best
    }

    /// Reads a progress and refuses a tempo that the app cannot play.
    public init(from decoder: any Decoder) throws {
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            tempo: try container.decodeIfPresent(Int.self, forKey: .tempo),
            best: try container.decodeIfPresent(Int.self, forKey: .best)
        )
        for value: Int in [tempo, best].compactMap(\.self) where !Tempo.supported.contains(value) {
            throw DecodingError.dataCorrupted(
                .init(
                    codingPath: decoder.codingPath,
                    debugDescription: "The app cannot play at \(value) percent."
                )
            )
        }
    }
}
