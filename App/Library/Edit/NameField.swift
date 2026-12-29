import SwiftUI

/// A field for a name, which counts as soon as the drummer leaves the field or the app.
struct NameField: View {
    /// What the field asks for.
    let prompt: String
    /// The present name.
    let name: String
    /// Takes the new name, which is never empty.
    let rename: (String) -> Void

    /// The words in the field.
    @State private var text: String = ""
    /// Tells whether the app is on the screen.
    @Environment(\.scenePhase)
    private var scenePhase: ScenePhase
    /// Tells whether the drummer types.
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(prompt, text: $text)
            .textSize(Theme.TextSize.title, weight: .semibold)
            .frame(minHeight: Theme.touchSize)
            .focused($isFocused)
            .modifier(EditLine(isActive: isFocused))
            .submitLabel(.done)
            .onChange(of: name, initial: true) { old, _ in
                // The files of a song can get another name while the drummer types one.
                if !isFocused || text == old {
                    text = name
                }
            }
            .onChange(of: isFocused) {
                if !isFocused {
                    commit()
                }
            }
            .onChange(of: scenePhase) {
                // The app can end in the background without another word to the field.
                if scenePhase == .background, isFocused {
                    submit(text)
                }
            }
            .onDisappear(perform: commit)
    }

    /// Hands a new name on, or shows the present one again if the field is empty.
    private func commit() {
        let typed: String = text
        // The new name comes back as the present one, unless the library refuses it.
        text = name
        submit(typed)
    }

    /// Hands a new name on, and leaves the words in the field as they are.
    private func submit(_ typed: String) {
        let trimmed: String = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty, trimmed != name {
            rename(trimmed)
        }
    }
}
