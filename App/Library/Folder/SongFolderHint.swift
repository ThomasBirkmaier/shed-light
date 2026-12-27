import SwiftUI

/// Tells a drummer without songs that the folder in iCloud Drive brings them.
struct SongFolderHint: View {
    /// The state of the app.
    let app: AppModel

    /// What the drummer can do.
    private var words: String {
        app.keeper?.state == .missing
            ? "With iCloud Drive turned on, ShedLight takes songs from a folder of its own and keeps them up to date."
            : "Put both into the folder \(CloudFolder.name) in iCloud Drive. The song comes in by itself and stays up "
                + "to date."
    }

    var body: some View {
        Text(words)
            .font(.system(size: Theme.TextSize.body))
            .foregroundStyle(.mutedInk)
    }
}
