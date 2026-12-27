import SwiftUI

/// The upper end of a page that changes a song or an album: its cover beside its name.
struct EditorHead: View {
    /// The space between the cover and the name in points.
    private static let spacing: CGFloat = 13

    /// The state of the app.
    let app: AppModel
    /// The album or the song.
    let owner: CoverOwner
    /// What the cover shows now.
    let art: CoverArt
    /// What the field for the name asks for.
    let prompt: String
    /// The present name.
    let name: String
    /// Takes the new name, which is never empty.
    let rename: (String) -> Void

    var body: some View {
        HStack(spacing: Self.spacing) {
            CoverMenu(app: app, owner: owner, art: art)
            NameField(prompt: prompt, name: name, rename: rename)
        }
        .padding(.vertical, Theme.margin)
    }
}
