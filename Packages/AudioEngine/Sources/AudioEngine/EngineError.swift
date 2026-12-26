/// Why the engine did not do what it was asked for.
///
/// Nothing changed then.
public enum EngineError: Error, Hashable, Sendable {
    /// The audio callback has too many commands waiting; try again later.
    case busy
    /// A value out of its range, or a list in the wrong order.
    case invalidArgument
    /// The call needs a song and none is loaded.
    case noSong
    /// Not enough memory.
    case outOfMemory
}
