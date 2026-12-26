import SwiftUI

/// Goes back to the library; the song plays on.
struct LibraryButton: View {
    /// The state of the app.
    let app: AppModel

    var body: some View {
        Button("Library", systemImage: "chevron.down") { app.isLibraryOpen = true }
            .buttonStyle(IconButtonStyle(size: Theme.TextSize.button, color: .ink))
            .accessibilityIdentifier("library")
    }
}
