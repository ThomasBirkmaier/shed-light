import SwiftUI
import UIKit

/// An invisible area that tells the exact time at which a finger goes down.
struct TouchDownArea: UIViewRepresentable {
    /// The view that receives the touches.
    final class TouchView: UIView {
        /// Takes the time of each touch.
        var touched: (TimeInterval) -> Void = { _ in
            // Set by the area.
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            super.touchesBegan(touches, with: event)
            if let time: TimeInterval = touches.map(\.timestamp).min() {
                touched(time)
            }
        }
    }

    /// Takes the time of each touch, in seconds on the clock of the display.
    let touched: (TimeInterval) -> Void

    func makeUIView(context _: Context) -> TouchView {
        TouchView()
    }

    func updateUIView(_ view: TouchView, context _: Context) {
        view.touched = touched
    }
}
