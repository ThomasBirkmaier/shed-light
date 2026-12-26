import Foundation
import Notation
import Testing

@testable import ShedLoop

/// Checks which settings hold for the whole app and that the app keeps them.
@Suite("Settings")
struct AppSettingsTests {
    /// The files of the test.
    private let folder: WorkFolder

    /// Prepares a new installation.
    init() throws {
        folder = try WorkFolder()
    }

    @Test("[SR-249909/AK-xdpy] draws blocks until the drummer chooses another style")
    func startsWithBlocks() {
        #expect(AppSettings.standard.style == .blocks)
    }

    @Test("[SR-249909/AK-p7kr] keeps the chosen style")
    func keepsStyle() throws {
        var settings: AppSettings = .standard
        settings.style = .handPath
        try FileStore(folder: folder.url).save(settings: settings)

        #expect(try FileStore(folder: folder.url).settings()?.style == .handPath)
    }
}
