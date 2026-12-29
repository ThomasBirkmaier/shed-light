import SwiftUI

/// A value that a drummer changes by pulling its bar: the name and the value stand above the bar.
struct ValueControl: View {
    /// The measures of the control in points.
    private enum Metrics {
        static let spacing: CGFloat = 7
        static let barHeight: CGFloat = 12
    }

    /// The name of the value.
    let name: String
    /// The place of the value on the bar, from 0 to 1.
    let share: Double
    /// The place of a value that a small line marks, or nothing.
    let notch: Double?
    /// The value in words.
    let text: String
    /// The change with one step of VoiceOver, as a part of the bar.
    let step: Double
    /// Takes the new place on the bar, from 0 to 1.
    let change: (Double) -> Void
    /// Hears about the end of a movement.
    let finish: () -> Void
    /// The place from which the thick part of the bar grows, from 0 to 1.
    var origin: Double = 0

    /// The place of the value when the finger came down.
    @State private var start: Double = 0
    /// Tells whether a finger pulls the bar.
    @State private var isPulled: Bool = false
    /// The length of the bar in points.
    @State private var length: CGFloat = 1

    var body: some View {
        VStack(spacing: Metrics.spacing) {
            HStack(spacing: Theme.spacing) {
                Text(name)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(text)
                    .monospacedDigit()
                    .foregroundStyle(isPulled ? .ink : .mutedInk)
            }
            .textSize(Theme.TextSize.choice)
            .lineLimit(1)
            ValueBar(
                share: share,
                notch: notch,
                axis: .horizontal,
                isMuted: false,
                isDragged: isPulled,
                origin: origin
            )
            .frame(height: Metrics.barHeight)
            .onGeometryChange(for: CGFloat.self) { geometry in
                geometry.size.width
            } action: { length in
                self.length = length
            }
        }
        .frame(minHeight: Theme.touchSize)
        .modifier(
            BarPull(
                length: length,
                isPulled: $isPulled,
                begin: { start = share },
                change: { way in move(to: start + way) },
                cancel: { move(to: start) },
                finish: finish
            )
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityValue(text)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .decrement:
                move(to: share - step)

            case .increment:
                move(to: share + step)

            @unknown default:
                return
            }
            finish()
        }
    }

    /// Hands on a new place that lies on the bar.
    private func move(to place: Double) {
        change(place.clamped(to: 0...1))
    }
}
