import Observation
import PracticeCore

/// The folder of the app in iCloud Drive.
extension AppModel: FolderStage {
    /// Tells whether new files would get in the way of a song that plays or opens.
    private var isOccupied: Bool { openingSong != nil || isGoingOn || practice?.session.isPlaying == true }

    /// Creates what keeps the library like the folder, or tells why that does not work.
    func makeKeeper(store: any FolderStore) -> FolderKeeper? {
        do {
            return try shelf.map { shelf in
                FolderKeeper(intake: try FolderIntake(for: shelf, store: store, stage: self))
            }
        } catch {
            problem = Problem(title: "The app cannot follow its folder in iCloud Drive", error: error)
            return nil
        }
    }

    /// Keeps the library like the folder until the task is cancelled, or tells why that does not work.
    func follow(_ folder: CloudFolder) async {
        do {
            let reader: FolderReader = .init(root: try await folder.wait { keeper?.loseFolder() })
            await CloudWatch().follow { places in
                await keeper?.take(FolderLook(files: await reader.files(at: places), source: reader))
            }
        } catch is CancellationError {
            // The app is no longer in front, so nobody needs the folder now.
        } catch {
            problem = Problem(title: "ShedLight could not open its folder in iCloud Drive", error: error)
        }
    }

    func waitForPause() async {
        let states = Observations { [weak self] in self?.isOccupied != true }
        for await isFree: Bool in states where isFree {
            return
        }
    }

    func refresh(_ songs: Set<LibrarySong.ID>, news: String) async {
        guard let song: LibrarySong.ID = openingSong ?? settings.openSong, songs.contains(song) else {
            return
        }
        await reopen()
        practice?.news = news
    }

    func report(_ problem: Problem) {
        self.problem = problem
    }
}
