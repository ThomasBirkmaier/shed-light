import SwiftUI

/// Tells a drummer without songs that the folder in iCloud Drive brings them.
struct SongFolderHint: View {
    /// The state of the app.
    let app: AppModel

    /// What the drummer can do.
    private var words: String {
        app.keeper?.state == .missing
            ? "When iCloud Drive is on, ShedLight adds songs from its own folder there and keeps them up to date."
            : "Put both in the \(CloudFolder.name) folder in iCloud Drive. The song is added automatically and stays "
                + "up to date."
    }

    var body: some View {
        Text(words)
            .font(.system(size: Theme.TextSize.body))
            .foregroundStyle(.mutedInk)
    }
}
