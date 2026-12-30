import SwiftUI

/// Follows a finger that pulls a lying bar on a page that scrolls.
struct BarPull: ViewModifier {
    /// How far a finger moves before the value follows, so that the page still scrolls, in points.
    private static let dragStart: CGFloat = 10

    /// The length of the bar in points.
    let length: Double
    /// Tells whether a finger pulls the bar.
    @Binding var isPulled: Bool
    /// Prepares for a finger that came down.
    let begin: () -> Void
    /// Takes the way of the finger since it began to pull, as a part of the bar.
    let change: (Double) -> Void
    /// Takes back what a finger changed that the page took away to scroll.
    let cancel: () -> Void
    /// Hears about the end of a movement.
    let finish: () -> Void

    /// The finger, or nothing if none pulls the bar.
    @State private var finger: ValueFinger?
    /// Tells whether a finger lies on the bar, also after the system took it away.
    @GestureState private var isDown: Bool = false

    func body(content: Content) -> some View {
        content
            .contentShape(.rect)
            .gesture(
                DragGesture(minimumDistance: Self.dragStart, coordinateSpace: .global)
                    .updating($isDown) { _, isDown, _ in isDown = true }
                    .onChanged(follow)
                    .onEnded(end)
            )
            .onChange(of: isDown) {
                if !isDown {
                    takeBack()
                }
            }
    }

    /// Changes the value with the finger: to the right is more, and across the bar nothing changes.
    private func follow(_ drag: DragGesture.Value) {
        let time: TimeInterval = drag.time.timeIntervalSinceReferenceDate
        if finger == nil {
            begin()
        }
        var current: ValueFinger =
            finger ?? ValueFinger(at: time, isUpright: false, reach: Self.dragStart)
        current.move(by: drag.translation, at: time)
        finger = current
        isPulled = current.way != nil
        if let way: Double = current.way {
            change(way / length)
        }
    }

    /// Ends the change where the finger rested last.
    private func end(_ drag: DragGesture.Value) {
        if let way: Double = finger?.lastWay(at: drag.time.timeIntervalSinceReferenceDate) {
            change(way / length)
            finish()
        }
        release()
    }

    /// Gives back the value from before a finger that the page took away.
    private func takeBack() {
        if finger?.way != nil {
            cancel()
        }
        release()
    }

    /// Forgets the finger.
    private func release() {
        finger = nil
        isPulled = false
    }
}
