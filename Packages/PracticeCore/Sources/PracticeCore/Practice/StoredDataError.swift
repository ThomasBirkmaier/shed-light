/// The reason why stored data cannot be read, besides damage that the decoder reports itself.
public enum StoredDataError: Error, Hashable, Sendable {
    /// A newer version of the app wrote the data in a form that this one does not know.
    case newerVersion(Int)
}
