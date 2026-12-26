import SwiftUI

/// A row that adds something with a name, such as an album.
struct NewNameRow: View {
    /// What the row adds, such as `New album`.
    let title: String
    /// Takes the name, which is never empty.
    let add: (String) -> Void

    /// Tells whether the app asks for the name.
    @State private var isAsking: Bool = false

    var body: some View {
        Button(title, systemImage: "plus") { isAsking = true }
            .frame(minHeight: Theme.touchSize)
            .modifier(NameQuestion(title: title, isAsking: $isAsking, add: add))
    }
}
