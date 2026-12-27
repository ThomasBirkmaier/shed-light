import PracticeCore
import SwiftUI

/// Asks which drum a key of a MIDI file plays.
struct KeyRow: View {
    /// The measures in points.
    private enum Metrics {
        /// The room for a number of three digits.
        static let numberWidth: CGFloat = 30
    }

    /// The number of the key.
    let key: UInt8
    /// The number of strokes on the key, or nothing if no song is meant.
    let strokeCount: Int?
    /// The drum of the key, or nothing if the app does not know it.
    let instrument: DrumInstrument?
    /// Takes the drum that the drummer chooses.
    let choose: (DrumInstrument?) -> Void

    /// The drum in the list of all.
    private var chosen: Binding<DrumInstrument?> {
        Binding {
            instrument
        } set: { chosen in
            choose(chosen)
        }
    }

    var body: some View {
        Menu {
            Picker("Drum", selection: chosen) {
                if instrument == nil {
                    Text("Choose").tag(DrumInstrument?.none)
                }
                ForEach(DrumInstrument.allCases, id: \.self) { instrument in
                    Text(instrument.title).tag(DrumInstrument?.some(instrument))
                }
            }
        } label: {
            HStack(spacing: Theme.spacing) {
                Text("\(key)")
                    .textSize(Theme.TextSize.choice)
                    .foregroundStyle(.mutedInk)
                    .fixedSize()
                    .frame(minWidth: Metrics.numberWidth, alignment: .leading)
                Text(instrument?.title ?? "Choose")
                    .textSize(Theme.TextSize.body, weight: instrument == nil ? .semibold : .regular)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let strokeCount: Int {
                    Text("\(strokeCount)×")
                        .textSize(Theme.TextSize.choice)
                        .foregroundStyle(.mutedInk)
                }
                MenuSign()
            }
            .monospacedDigit()
            .lineLimit(1)
            .frame(minHeight: Theme.touchSize)
            .contentShape(.rect)
        }
        .foregroundStyle(.ink)
        .accessibilityLabel(
            "Note \(key)" + (strokeCount.map { count in ", " + count.counting("stroke") } ?? "")
        )
        .accessibilityValue(instrument?.title ?? "Not chosen")
    }
}
