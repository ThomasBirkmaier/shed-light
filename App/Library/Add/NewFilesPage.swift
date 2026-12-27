import SwiftUI

/// The page of the library for the files that wait to come into it.
struct NewFilesPage: View {
    /// The state of the app.
    let app: AppModel

    /// The songs that wait.
    ///
    /// The page keeps them, so that it does not become empty while it goes away.
    @State private var tray: ImportTray?

    var body: some View {
        if let tray: ImportTray {
            AddSongsScreen(app: app, tray: tray)
        }
    }

    /// Creates the page for the songs that wait at the moment.
    init(app: AppModel) {
        self.app = app
        _tray = State(initialValue: app.tray)
    }
}
