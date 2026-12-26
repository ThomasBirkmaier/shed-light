/// The reason why the app does not change the library as the drummer asked.
enum LibraryError: Error {
    /// Another album has this name.
    case usedName(String)
}
