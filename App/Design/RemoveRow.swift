import SwiftUI

/// A row that deletes something after a question, because nobody can take that back.
struct RemoveRow: View {
    /// What the row does, such as `Delete song`.
    let title: String
    /// What goes with it, and what stays.
    let consequence: String
    /// Deletes it.
    let remove: () -> Void

    /// Tells whether the app asks.
    @State private var isAsking: Bool = false

    var body: some View {
        Button {
            isAsking = true
        } label: {
            Text(title)
                .textSize(Theme.TextSize.body)
                .frame(maxWidth: .infinity, minHeight: Theme.touchSize, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .confirmationDialog(consequence, isPresented: $isAsking, titleVisibility: .visible) {
            Button(title, role: .destructive, action: remove)
        }
    }
}
