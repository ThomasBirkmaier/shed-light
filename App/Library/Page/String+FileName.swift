nonisolated extension String {
    /// The name of a file as the Files app shows it, because the system keeps a slash in it as a colon.
    var shownFileName: String { replacing(":", with: "/") }
}
