import PracticeCore

/// The practice of the drummer, which new files must not disturb.
protocol FolderStage: AnyObject {
    /// Waits until no song plays or opens.
    func waitForPause() async

    /// Opens the song on the screen again if it is one of those that changed, and says so.
    func refresh(_ songs: Set<LibrarySong.ID>, news: String) async

    /// Tells the drummer why something did not work that they asked for.
    func report(_ problem: Problem)
}
