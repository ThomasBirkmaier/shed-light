import PracticeCore
import SwiftUI

/// Chooses what follows the end of a song: the next one of the list, after the last one the first one, or itself.
struct RepeatControl: View {
    /// The state of the app.
    let app: AppModel
    /// What kind of list the songs belong to, such as `Playlist`.
    let kind: String

    var body: some View {
        SettingRow(name: "Repeat") {
            ChoiceControl(
                choices: [
                    Choice(title: "Off", value: Repetition.off),
                    Choice(title: kind, value: .list),
                    Choice(title: "One song", value: .song)
                ],
                chosen: app.settings.practice.repetition,
                choose: app.setRepetition
            )
        }
    }
}
