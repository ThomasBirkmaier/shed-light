import PracticeCore
import SwiftUI

/// How much louder the recordings of the open song play: in a sentence, and on a bar that a finger moves.
struct GainSection: View {
    /// The measures in points unless a comment says otherwise.
    private enum Metrics {
        static let barHeight: CGFloat = 12
        static let spacing: CGFloat = 14
        /// The room for the largest value.
        static let valueWidth: CGFloat = 72
        /// How far a finger moves before the value follows, so that the page still scrolls.
        static let dragStart: CGFloat = 10
        /// The change with one step of VoiceOver, in decibels.
        static let step: Double = 1
    }

    /// The song on the screen, which is the one of the page.
    let practice: PracticeModel

    /// The finger that changes the gain, or nothing if none does.
    @State private var finger: ValueFinger?
    /// Tells whether a finger lies on the bar, also after the system took it away.
    @GestureState private var isDown: Bool = false
    /// The gain that the finger found, or nothing if no finger came down yet.
    @State private var pull: GainPull?
    /// The length of the bar in points.
    @State private var length: CGFloat = 1

    /// The gain with which the song plays, in decibels.
    private var gain: Double { practice.session.gainDecibels }

    var body: some View {
        let words: GainWords = .init(practice.session)
        VStack(alignment: .leading, spacing: 0) {
            LibraryHeading(title: "Loudness")
            OfferLine(warning: nil, text: words.text, offer: words.isChosen ? "Undo" : nil) {
                practice.send(.setGain(decibels: nil))
            }
            bar(value: words.value)
        }
    }

    /// The bar with the value beside it.
    private func bar(value: String) -> some View {
        HStack(spacing: Metrics.spacing) {
            ValueBar(
                share: GainScale.share(of: gain),
                notch: GainScale.share(of: 0),
                axis: .horizontal,
                isMuted: false,
                isDragged: finger?.way != nil
            )
            .frame(height: Metrics.barHeight)
            .onGeometryChange(for: CGFloat.self) { geometry in
                geometry.size.width
            } action: { length in
                self.length = length
            }
            Text(value)
                .font(.system(size: Theme.TextSize.body))
                .monospacedDigit()
                .lineLimit(1)
                .frame(width: Metrics.valueWidth, alignment: .trailing)
        }
        .frame(height: Theme.touchSize)
        .contentShape(.rect)
        .gesture(
            DragGesture(minimumDistance: Metrics.dragStart, coordinateSpace: .global)
                .updating($isDown) { _, isDown, _ in isDown = true }
                .onChanged(follow)
                .onEnded(finish)
        )
        .onChange(of: isDown) {
            if !isDown {
                takeBack()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Loudness of the song")
        .accessibilityValue(value)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .decrement:
                choose(gain - Metrics.step)

            case .increment:
                choose(gain + Metrics.step)

            @unknown default:
                break
            }
        }
    }

    /// Lets the song play with another gain in decibels, or with the one that the app decides.
    private func choose(_ decibels: Double?) {
        if decibels != practice.session.record.chosenGain {
            practice.send(.setGain(decibels: decibels))
        }
    }

    /// Changes the gain with the finger: to the right is louder, and across the bar nothing changes.
    private func follow(_ drag: DragGesture.Value) {
        let time: TimeInterval = drag.time.timeIntervalSinceReferenceDate
        var current: ValueFinger = finger ?? ValueFinger(at: time, isUpright: false)
        if finger == nil {
            pull = GainPull(on: practice.session)
        }
        current.move(by: drag.translation, at: time)
        finger = current
        change(by: current.way)
    }

    /// Ends the change where the finger rested last.
    private func finish(_ drag: DragGesture.Value) {
        change(by: finger?.lastWay(at: drag.time.timeIntervalSinceReferenceDate))
        finger = nil
    }

    /// Changes the gain by a way of the finger along the bar in points.
    private func change(by way: Double?) {
        if let way: Double, let pull: GainPull {
            choose(pull.choice(after: way / length))
        }
    }

    /// Gives the song the gain from before a finger that the page took away to scroll.
    private func takeBack() {
        if finger?.way != nil, let pull: GainPull {
            choose(pull.chosen)
        }
        finger = nil
    }
}
