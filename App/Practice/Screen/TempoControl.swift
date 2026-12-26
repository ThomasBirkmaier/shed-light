import PracticeCore
import SwiftUI

/// The tempo: a finger that moves anywhere on the number or the bar changes it, and a tap goes back to the original.
struct TempoControl: View {
    /// The measures of the control in points unless a comment says otherwise.
    private enum Metrics {
        /// The size of the number, of its unit and of the original tempo on an upright iPhone, and on one on its side.
        static let uprightSize: CGFloat = 68
        static let wideSize: CGFloat = 48
        static let uprightUnitSize: CGFloat = 30
        static let wideUnitSize: CGFloat = 20
        static let uprightOriginalSize: CGFloat = 17
        /// How much closer the digits stand than usual, as a share of their size.
        static let tracking: CGFloat = -0.046
        static let unitSpacing: CGFloat = 5
        /// The height of the number and of the bar.
        static let uprightHeight: CGFloat = 72
        static let wideHeight: CGFloat = 74
        static let uprightBarHeight: CGFloat = 42
        static let wideBarHeight: CGFloat = 40
        static let barHeight: CGFloat = 36
        /// How far a finger moves before the tempo follows.
        static let dragStart: CGFloat = 6
    }

    /// What the drummer practices.
    let model: PracticeModel
    /// Tells whether the iPhone lies on its side.
    let isWide: Bool

    /// The finger that changes the tempo, or nothing if none does.
    @State private var finger: TempoDrag?
    /// The number of tempos that a finger has passed, which the drummer feels.
    @State private var passedStops: Int = 0
    /// The width of the control in points.
    @State private var width: CGFloat = 0

    /// The state of practicing that the screen shows.
    private var session: PracticeSession { model.shown }
    /// The words for what the screen shows.
    private var wording: PracticeWording { PracticeWording(session: session) }

    var body: some View {
        VStack(spacing: 0) {
            number
                .frame(height: isWide ? Metrics.wideHeight : Metrics.uprightHeight)
            ValueBar(
                share: share(of: session.beatsPerMinute),
                notch: wording.isOriginalTempo ? nil : share(of: session.originalBeatsPerMinute),
                axis: .horizontal,
                isActive: true,
                isDragged: finger != nil
            )
            .frame(height: Metrics.barHeight)
            .frame(height: isWide ? Metrics.wideBarHeight : Metrics.uprightBarHeight, alignment: .top)
        }
        .contentShape(.rect)
        .onTapGesture(coordinateSpace: .global) { point in
            model.send(.toggleTempo)
            showBubble(at: point)
            model.bubble.release(after: BubbleModel.stay)
        }
        .gesture(
            DragGesture(minimumDistance: Metrics.dragStart, coordinateSpace: .global)
                .onChanged(follow)
                .onEnded { _ in
                    finger = nil
                    model.bubble.release(after: BubbleModel.stay)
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

    /// The tempo in large digits with the original one beside or below it.
    private var number: some View {
        let layout: AnyLayout =
            isWide
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Theme.spacing))
        let size: CGFloat = isWide ? Metrics.wideSize : Metrics.uprightSize
        return layout {
            HStack(alignment: .firstTextBaseline, spacing: Metrics.unitSpacing) {
                Text(session.beatsPerMinute, format: .number)
                    .font(.system(size: size, weight: .medium))
                    .tracking(size * Metrics.tracking)
                Text("BPM")
                    .font(.system(size: isWide ? Metrics.wideUnitSize : Metrics.uprightUnitSize))
                    .foregroundStyle(.mutedInk)
            }
            if !isWide {
                Spacer(minLength: 0)
            }
            Text(wording.originalTempo)
                .font(.system(size: isWide ? Theme.TextSize.detail : Metrics.uprightOriginalSize))
                .foregroundStyle(.mutedInk)
        }
        .monospacedDigit()
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Returns the place of a tempo on the bar, from 0 to 1.
    private func share(of tempo: Int) -> Double {
        let supported: ClosedRange<Int> = session.supportedBeatsPerMinute
        return Double(tempo - supported.lowerBound)
            / Double(max(1, supported.upperBound - supported.lowerBound))
    }

    /// Changes the tempo from stop to stop while the finger moves: to the right or up is faster.
    private func follow(_ drag: DragGesture.Value) {
        let current: TempoDrag =
            finger ?? TempoDrag(in: session, along: drag.translation, onBarOfWidth: width)
        finger = current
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
                share: share(of: session.beatsPerMinute),
                point: point
            )
        )
    }
}
