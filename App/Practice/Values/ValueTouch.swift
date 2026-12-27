import SwiftUI

/// Follows a finger on the control of a value: a tap, a look, or a movement along the bar.
struct ValueTouch: ViewModifier {
    /// The value.
    let value: HeldValue
    /// Tells whether the bar stands, so that up is more.
    let isUpright: Bool
    /// Knows on which control a finger lies.
    let held: HeldValueModel
    /// Prepares for a finger that came down.
    let begin: () -> Void
    /// Changes the value by the way that the finger has made along the bar in points.
    let change: (Double) -> Void
    /// Does what a tap means.
    let tap: () -> Void

    /// The finger, or nothing if none lies on the control.
    @State private var finger: ValueFinger?
    /// Tells whether a finger lies on the control, also after the system took it away.
    @GestureState private var isDown: Bool = false

    func body(content: Content) -> some View {
        content
            .contentShape(.rect)
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .updating($isDown) { _, isDown, _ in isDown = true }
                    .onChanged(follow)
                    .onEnded(finish)
            )
            .onChange(of: isDown) {
                if !isDown {
                    // The system can take a finger away, for example for a call. That is neither a tap nor a change.
                    release()
                }
            }
            .onDisappear(perform: release)
    }

    /// Tells whether the finger came down where it pulls the notes aside and does not change a value.
    private func isAtEdge(_ drag: DragGesture.Value) -> Bool { drag.startLocation.x <= NotesSlide.reach }

    /// Follows the finger.
    private func follow(_ drag: DragGesture.Value) {
        guard !isAtEdge(drag) else {
            return
        }
        let time: TimeInterval = drag.time.timeIntervalSinceReferenceDate
        if finger == nil {
            held.hold(value)
            begin()
        }
        var current: ValueFinger = finger ?? ValueFinger(at: time, isUpright: isUpright)
        current.move(by: drag.translation, at: time)
        finger = current
        if let way: Double = current.way {
            change(way)
        }
    }

    /// Does what the finger wanted at its end.
    private func finish(_ drag: DragGesture.Value) {
        guard !isAtEdge(drag) else {
            return
        }
        let time: TimeInterval = drag.time.timeIntervalSinceReferenceDate
        if let way: Double = finger?.lastWay(at: time) {
            change(way)
        } else if finger?.isTap(at: time) == true {
            tap()
        }
        release()
    }

    /// Forgets the finger.
    private func release() {
        finger = nil
        held.release(value)
    }
}
