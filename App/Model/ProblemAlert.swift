import SwiftUI

/// Tells what went wrong while the app keeps running.
struct ProblemAlert: ViewModifier {
    /// The state of the app.
    let app: AppModel

    /// Tells whether a problem is shown.
    private var isShown: Binding<Bool> {
        Binding {
            app.problem != nil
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
