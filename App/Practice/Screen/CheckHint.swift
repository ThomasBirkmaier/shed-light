import PracticeCore
import SwiftUI

/// The button that leads to the page of the song as long as nobody knows whether its notes lie right.
struct CheckHint: View {
    /// The state of the app.
    let app: AppModel
    /// The open song.
    let model: PracticeModel

    var body: some View {
        if model.session.song.placement.needsCheck {
            Button("Check notes", action: app.checkNotes)
                .buttonStyle(PillButtonStyle(isFilled: false))
                // The notes need the room, so the button keeps its size.
                .dynamicTypeSize(.large)
                .accessibilityHint("Shows how the notes line up with the recording")
        }
    }
}
