/// The reason why the app does not change the library as the drummer asked.
enum LibraryError: Error {
    /// The file that the drummer chose for a cover is not a picture.
    case unreadablePicture

    /// Another album has this name.
    case usedName(String)
}
