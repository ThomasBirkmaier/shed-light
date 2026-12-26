/// The reason why the app cannot use a stored memory, besides damage that the decoder reports itself.
public enum FolderMemoryError: Error, Hashable, Sendable {
    /// A newer version of the app wrote it in a form that this one does not know.
    case newerVersion(Int)
}
