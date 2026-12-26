import PracticeCore
import SwiftUI

/// Changes the tempo with a finger that moves anywhere in the view, and switches it with a tap.
struct TempoTouch: ViewModifier {
    /// How far a finger moves before the tempo follows, in points.
    private static let dragStart: CGFloat = 6

    /// What the drummer practices.
    let model: PracticeModel
    /// Tells whether a finger changes the tempo.
    @Binding var isDragged: Bool

    /// The finger that changes the tempo, or nothing if none does.
    @State private var finger: TempoDrag?
    /// The number of tempos that a finger has passed, which the drummer feels.
    @State private var passedStops: Int = 0
    /// The width of the view in points.
    @State private var width: CGFloat = 0

    /// The state of practicing that the screen shows.
    private var session: PracticeSession { model.shown }
    /// The words for what the screen shows.
    private var wording: PracticeWording { PracticeWording(session: session) }

    func body(content: Content) -> some View {
        content
            .contentShape(.rect)
            .onTapGesture { model.send(.toggleTempo) }
            .gesture(
                DragGesture(minimumDistance: Self.dragStart, coordinateSpace: .global)
                    .onChanged(follow)
                    .onEnded { _ in
                        finger = nil
                        isDragged = false
                        model.bubble.release()
                    }
            )
            .onGeometryChange(for: CGFloat.self) { geometry in
                geometry.size.width
            } action: { width in
                self.width = width
            }
            .sensoryFeedback(.selection, trigger: passedStops)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Tempo")
            .accessibilityValue("\(wording.tempo), \(wording.originalTempo)")
            .accessibilityHint("Switches between the original and the last slow tempo")
            .accessibilityIdentifier("tempo")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { model.send(.toggleTempo) }
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .decrement:
                    model.send(.stepTempo(-1))

                case .increment:
                    model.send(.stepTempo(1))

                @unknown default:
                    break
                }
            }
    }

    /// Changes the tempo from stop to stop while the finger moves: to the right or up is faster.
    private func follow(_ drag: DragGesture.Value) {
        let current: TempoDrag =
            finger ?? TempoDrag(in: session, along: drag.translation, onBarOfWidth: width)
        finger = current
        isDragged = true
        let tempo: Int = current.tempo(after: drag.translation)
        if tempo != session.beatsPerMinute {
            passedStops += 1
            model.send(.setTempo(beatsPerMinute: tempo))
        }
        showBubble(at: drag.location)
    }

    /// Shows the tempo beside the finger.
    private func showBubble(at point: CGPoint) {
        model.bubble.show(
            Bubble(
                value: String(session.beatsPerMinute),
                name: wording.isOriginalTempo ? "Original" : "BPM",
                share: session.share(ofTempo: session.beatsPerMinute),
                isMuted: false,
                point: point
            )
        )
    }
}
