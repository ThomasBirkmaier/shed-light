/// The reason why the app takes nothing from its folder for now, besides the errors of the system.
nonisolated enum FolderError: Error {
    /// A file is no longer the one that the app looked at. The next look finds the new version.
    case changed
}
