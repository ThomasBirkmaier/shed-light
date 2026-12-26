import SwiftUI

/// Asks for the name of something new, such as an album.
struct NameQuestion: ViewModifier {
    /// What gets the name, such as `New album`.
    let title: String
    /// Tells whether the app asks for the name.
    @Binding var isAsking: Bool
    /// Takes the name, which is never empty.
    let add: (String) -> Void

    /// The name.
    @State private var name: String = ""

    func body(content: Content) -> some View {
        content
            .onChange(of: isAsking) {
                if isAsking {
                    name = ""
                }
            }
            .alert(title, isPresented: $isAsking) {
                TextField("Name", text: $name)
                Button("Cancel", role: .cancel) {
                    isAsking = false
                }
                Button("Add") {
                    let trimmed: String = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmed.isEmpty {
                        add(trimmed)
                    }
                }
            }
    }
}
