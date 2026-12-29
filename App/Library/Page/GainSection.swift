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
        /// The change with one step of VoiceOver, in decibels.
        static let step: Double = 1
    }

    /// The song on the screen, which is the one of the page.
    let practice: PracticeModel

    /// Tells whether a finger changes the gain.
    @State private var isPulled: Bool = false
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
                isDragged: isPulled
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
        .modifier(
            BarPull(
                length: length,
                isPulled: $isPulled,
                begin: { pull = GainPull(on: practice.session) },
                change: { way in change(by: way) },
                cancel: { choose(pull?.chosen) },
                finish: {
                    // The gain counts at once.
                }
            )
        )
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

    /// Changes the gain by a way of the finger, as a part of the bar.
    private func change(by way: Double) {
        if let pull: GainPull {
            choose(pull.choice(after: way))
        }
    }
}
