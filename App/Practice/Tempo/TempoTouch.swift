import PracticeCore
import SwiftUI

/// Changes the tempo with a finger that moves to the side anywhere in the view, and switches it with a tap.
struct TempoTouch: ViewModifier {
    /// What the drummer practices.
    let model: PracticeModel

    /// The finger that changes the tempo, or nothing before the first one.
    @State private var drag: TempoDrag?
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
            .modifier(
                ValueTouch(value: .tempo, isUpright: false, held: model.held) {
                    drag = TempoDrag(in: session, onBarOfWidth: width)
                } change: { way in
                    change(after: way)
                } tap: {
                    model.send(.toggleTempo)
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
            .accessibilityHint("Switches between the original tempo and your last tempo")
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

    /// Changes the tempo from stop to stop while the finger moves: to the right is faster.
    private func change(after way: Double) {
        guard let tempo: Int = drag?.tempo(after: way), tempo != session.beatsPerMinute else {
            return
        }
        passedStops += 1
        model.send(.setTempo(beatsPerMinute: tempo))
    }
}
