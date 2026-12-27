import SwiftUI

/// Goes back to the library; the song plays on.
struct LibraryButton: View {
    /// The state of the app.
    let app: AppModel

    var body: some View {
        Button("Library", systemImage: "chevron.backward", action: open)
            .buttonStyle(IconButtonStyle(size: Theme.TextSize.button, color: .ink))
            .accessibilityIdentifier("library")
    }

    /// Opens the library, unless the finger pulled the notes and brought them back.
    private func open() {
        if !app.slide.hasFinger {
            app.isLibraryOpen = true
        }
    }
}
