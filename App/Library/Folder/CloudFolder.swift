import Foundation

/// The folder of the app in iCloud Drive, into which the drummer puts songs.
nonisolated struct CloudFolder: Sendable {
    /// The folder that Apple keeps for the app.
    static let standard: Self = .init(pause: .seconds(searchPause)) {
        FileManager.default.url(forUbiquityContainerIdentifier: container)
    }

    /// The name of the container at Apple, which the property list and the entitlements of the app repeat.
    static let container: String = "iCloud.com.thomasbirkmaier.shedlight"

    /// The name under which iCloud Drive shows the folder, which the property list of the app repeats.
    static let name: String = "ShedLight"

    /// The seconds between two searches, so that a phone without iCloud Drive has next to nothing to do.
    private static let searchPause: Int = 5

    /// The time between two searches for a container that is not there.
    private let pause: Duration
    /// Finds the container on the iPhone, or nothing if iCloud Drive is off.
    private let findContainer: @Sendable () -> URL?

    /// Uses a container that may not be there yet.
    init(pause: Duration, findContainer: @escaping @Sendable () -> URL?) {
        self.pause = pause
        self.findContainer = findContainer
    }

    /// Opens the folder as soon as iCloud Drive has it.
    ///
    /// The system can deny a folder for a moment that is there, such as right after the start of the app.
    ///
    /// - Parameter reportAbsence: Learns each time that the folder is not there.
    /// - Returns: The place of the folder.
    /// - Throws: `CancellationError`, or the error of the system if the folder cannot be written.
    func wait(reportAbsence: () -> Void) async throws -> URL {
        while true {
            if let place: URL = try await open() {
                return place
            }
            reportAbsence()
            try await Task.sleep(for: pause)
        }
    }

    /// Opens the folder and makes sure that iCloud Drive shows it.
    ///
    /// iCloud can need seconds for the first answer, so this never runs on the main thread.
    ///
    /// - Returns: The place of the folder, or nothing if iCloud Drive is off.
    /// - Throws: The error of the system if the folder cannot be written.
    @concurrent
    @discardableResult
    func open() async throws -> URL? {
        guard let place: URL = findContainer() else {
            return nil
        }
        // iCloud Drive shows only what stands in this folder of the container.
        let folder: URL = place.appending(path: "Documents", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        if try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil).isEmpty {
            // iCloud Drive hides an empty folder.
            try NSFileCoordinator.write(to: folder.appending(path: FolderGuide.fileName)) { file in
                try Data(FolderGuide.text.utf8).write(to: file)
            }
        }
        return folder
    }
}
