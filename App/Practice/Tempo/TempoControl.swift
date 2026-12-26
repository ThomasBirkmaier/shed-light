import PracticeCore
import SwiftUI

/// The tempo below the notes of an upright iPhone: a finger that moves anywhere on it changes it, and a tap leads to
/// the original one and back.
struct TempoControl: View {
    /// The measures of the control in points unless a comment says otherwise.
    private enum Metrics {
        /// The size of the number and of its unit.
        static let size: CGFloat = 68
        static let unitSize: CGFloat = 30
        /// How much closer the digits stand than usual.
        static let tracking: CGFloat = -3.2
        static let unitSpacing: CGFloat = 5
        /// The height of the number and of the bar.
        static let height: CGFloat = 72
        static let barHeight: CGFloat = 42
    }

    /// What the drummer practices.
    let model: PracticeModel

    /// Tells whether a finger changes the tempo.
    @State private var isDragged: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: Theme.spacing) {
                HStack(alignment: .firstTextBaseline, spacing: Metrics.unitSpacing) {
                    Text(model.shown.beatsPerMinute, format: .number)
                        .font(.system(size: Metrics.size, weight: .medium))
                        .tracking(Metrics.tracking)
                    Text("BPM")
                        .font(.system(size: Metrics.unitSize))
                        .foregroundStyle(.mutedInk)
                }
                .monospacedDigit()
                .lineLimit(1)
                Spacer(minLength: 0)
                OriginalTempo(wording: PracticeWording(session: model.shown), size: Theme.TextSize.body)
            }
            .frame(height: Metrics.height)
            TempoBar(session: model.shown, isDragged: isDragged)
                .frame(height: Metrics.barHeight, alignment: .top)
        }
        .modifier(TempoTouch(model: model, isDragged: $isDragged))
    }
}
