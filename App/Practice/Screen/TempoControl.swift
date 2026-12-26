import PracticeCore
import SwiftUI

/// The tempo: a tap on a sign goes one step, a finger that moves sideways goes percent by percent.
struct TempoControl: View {
    /// The width of the control beside other ones.
    static let wideWidth: CGFloat = 206

    /// The height of the line that shows the tempo.
    private static let lineHeight: CGFloat = 3
    /// The size of the mark for the best tempo so far.
    private static let bestMarkHeight: CGFloat = 9
    /// How far a finger moves for one percent, in points.
    private static let dragDistance: CGFloat = 3
    /// How far a finger moves before the tempo follows, in points.
    private static let dragStart: CGFloat = 4

    /// What the drummer practices.
    let model: PracticeModel

    /// The tempo at which the finger went down, or nothing if none is down.
    @State private var dragTempo: Int?

    /// The state of practicing.
    private var session: PracticeSession { model.session }
    /// The words for the state of practicing.
    private var wording: PracticeWording { PracticeWording(session: session) }
    /// The best tempo so far, or nothing if there is none.
    private var best: Int? {
        let tempo: Int = session.record.best(for: session.target)
        return tempo > 0 ? tempo : nil
    }

    var body: some View {
        HStack(spacing: 0) {
            stepButton("Slower", symbol: "minus", steps: -1)
            value
            stepButton("Faster", symbol: "plus", steps: 1)
        }
        .frame(height: Theme.touchSize)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tempo")
        .accessibilityValue("\(wording.tempo), \(wording.beatsPerMinute)")
        .accessibilityIdentifier("tempo")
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

    /// The tempo in numbers above a line that shows it.
    private var value: some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.spacing) {
            Text(wording.tempo)
                .font(.narrow(Theme.TextSize.tempo, weight: .heavy))
            Text(wording.beatsPerMinute)
                .font(.narrow(Theme.TextSize.detail, weight: .semibold))
                .foregroundStyle(.mutedInk)
        }
        .lineLimit(1)
        .fixedSize()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottom) { line }
        .contentShape(.rect)
        .gesture(
            DragGesture(minimumDistance: Self.dragStart)
                .onChanged { drag in
                    let start: Int = dragTempo ?? session.tempo
                    dragTempo = start
                    let tempo: Int = start + Int((drag.translation.width / Self.dragDistance).rounded())
                    if tempo != session.tempo, Tempo.supported.contains(tempo) {
                        model.send(.setTempo(tempo))
                    }
                }
                .onEnded { _ in dragTempo = nil }
        )
    }

    /// The line that shows the tempo and the best one so far.
    private var line: some View {
        GeometryReader { geometry in
            let width: CGFloat = geometry.size.width
            ZStack(alignment: .bottomLeading) {
                Capsule()
                    .fill(.track)
                Capsule()
                    .fill(.ink)
                    .frame(width: width * share(of: session.tempo))
                if let best: Int {
                    Capsule()
                        .fill(.success)
                        .frame(width: Self.lineHeight, height: Self.bestMarkHeight)
                        .offset(x: width * share(of: best))
                }
            }
        }
        .frame(height: Self.lineHeight)
    }

    /// A button that goes one step.
    private func stepButton(_ title: String, symbol: String, steps: Int) -> some View {
        Button(title, systemImage: symbol) { model.send(.stepTempo(steps)) }
            .labelStyle(.iconOnly)
            .font(.system(size: Theme.TextSize.button))
            .foregroundStyle(.mutedInk)
            .frame(width: Theme.touchSize, height: Theme.touchSize)
            .contentShape(.rect)
            .buttonStyle(.plain)
            .buttonRepeatBehavior(.enabled)
    }

    /// The place of a tempo on the line, from 0 to 1.
    private func share(of tempo: Int) -> CGFloat {
        let range: ClosedRange<Int> = Tempo.supported
        return CGFloat(tempo - range.lowerBound) / CGFloat(range.count - 1)
    }
}
