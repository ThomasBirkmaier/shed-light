/// The reason why a file gives no drum map.
enum DrumMapError: Error {
    /// The file with this name holds something else.
    case unreadable(String)
}
