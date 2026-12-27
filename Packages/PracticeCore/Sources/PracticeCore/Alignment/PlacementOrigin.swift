/// Where the strokes were before the drummer moved them.
struct PlacementOrigin: Hashable, Codable {
    /// The second of the recording at which the MIDI file started.
    let start: Double

    /// Where this place came from.
    let source: PlacementSource
}
