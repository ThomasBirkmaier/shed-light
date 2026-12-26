import SwiftUI

/// A row that adds something with a name, such as an album.
struct NewNameRow: View {
    /// What the row adds, such as `New album`.
    let title: String
    /// Takes the name, which is never empty.
    let add: (String) -> Void

    /// Tells whether the app asks for the name.
    @State private var isAsking: Bool = false
    /// The name.
    @State private var name: String = ""

    var body: some View {
        Button(title, systemImage: "plus") {
            name = ""
            isAsking = true
        }
        .frame(minHeight: Theme.touchSize)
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
