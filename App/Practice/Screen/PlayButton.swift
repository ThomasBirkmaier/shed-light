import PracticeCore
import SwiftUI

/// The button that starts and stops the song, with a ring that runs around it once in each round.
struct PlayButton: View {
    /// The measures of the button in points unless a comment says otherwise.
    private enum Metrics {
        /// The space between the edge of the button and its head, also under a finger.
        static let gap: CGFloat = 7.5
        static let pressedGap: CGFloat = 9.5
        static let symbolSize: CGFloat = 22
        static let numberSize: CGFloat = 34
        static let ringWidth: CGFloat = 3
        /// The time between two pictures of the ring in seconds; it moves slowly.
        static let ringInterval: TimeInterval = 0.033
        /// A quarter of a turn back, so that the ring starts at the top.
        static let ringStart: Angle = .degrees(quarterTurn)

        private static let quarterTurn: Double = -90
    }

    /// The look of the head of the button.
    private struct Style: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .labelStyle(.iconOnly)
                .font(.system(size: Metrics.symbolSize))
                .foregroundStyle(.stage)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background {
                    Circle()
                        .fill(.ink)
                        .padding(configuration.isPressed ? Metrics.pressedGap : Metrics.gap)
                }
                .contentShape(.circle)
        }
    }

    /// What the drummer practices.
    let model: PracticeModel
    /// The size of the button in points.
    let size: CGFloat

    /// Tells whether the song plays.
    private var isPlaying: Bool { model.session.isPlaying }

    var body: some View {
        Button {
            model.tap(at: ProcessInfo.processInfo.systemUptime)
        } label: {
            if let countIn: CountIn = model.countIn {
                Text(countIn.beat, format: .number)
                    .font(.system(size: Metrics.numberSize, weight: .semibold))
                    .monospacedDigit()
            } else {
                Label(
                    isPlaying ? "Stop" : "Play",
                    systemImage: isPlaying ? "pause.fill" : "play.fill"
                )
            }
        }
        .buttonStyle(Style())
        .background { ring }
        .frame(width: size, height: size)
        .accessibilityLabel(isPlaying ? "Stop" : "Play")
        .accessibilityHint(isPlaying ? "" : "Tap twice at once to start from the beginning")
        .accessibilityIdentifier("play")
    }

    /// The ring that shows how much of the round has played.
    private var ring: some View {
        ZStack {
            Circle()
                .strokeBorder(.faintInk)
            TimelineView(.animation(minimumInterval: Metrics.ringInterval, paused: !isPlaying)) { _ in
                Circle()
                    .inset(by: Metrics.ringWidth.half)
                    .trim(from: 0, to: model.roundShare)
                    .stroke(.ink, lineWidth: Metrics.ringWidth)
                    .rotationEffect(Metrics.ringStart)
            }
        }
        .accessibilityHidden(true)
    }
}
