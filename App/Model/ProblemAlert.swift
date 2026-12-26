import SwiftUI

/// Tells what went wrong while the app keeps running.
///
/// A screen that is covered by another one cannot show an alert, so each layer of the app carries its own.
struct ProblemAlert: ViewModifier {
    /// The state of the app.
    let app: AppModel
    /// Tells whether another screen lies over this one.
    let isCovered: Bool

    /// Tells whether a problem is shown.
    private var isShown: Binding<Bool> {
        Binding {
            app.problem != nil && !isCovered
        } set: { isShown in
            if !isShown {
                app.problem = nil
            }
        }
    }

    func body(content: Content) -> some View {
        content.alert(app.problem?.title ?? "", isPresented: isShown) {
            Button("OK", role: .cancel) {
                app.problem = nil
            }
        } message: {
            Text(app.problem?.message ?? "")
        }
    }
}
