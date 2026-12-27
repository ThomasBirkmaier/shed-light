import SwiftUI

/// Shows something, or the sign of progress in its place once some work takes longer than a moment.
///
/// Most songs open at once, and a sign that comes and goes again within a blink would only be unrest.
struct LateProgress<Content: View>: View {
    /// How long the work may take without the sign, in seconds.
    private let patience: Double = 0.3
    /// Tells whether the work goes on.
    let isBusy: Bool
    /// What the sign takes the place of.
    @ViewBuilder let content: Content

    /// Tells whether the work already takes longer than a moment.
    @State private var isLate: Bool = false

    var body: some View {
        ZStack {
            content
                .opacity(isLate ? 0 : 1)
            if isLate {
                ProgressView()
            }
        }
        .task(id: isBusy) {
            isLate = false
            if isBusy {
                try? await Task.sleep(for: .seconds(patience))
                isLate = !Task.isCancelled
            }
        }
    }
}
