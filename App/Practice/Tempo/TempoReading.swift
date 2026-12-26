import SwiftUI

/// The tempo as a large number with its unit.
struct TempoReading: View {
    /// The tempo in beats per minute.
    let tempo: Int
    /// The measures.
    let style: ReadingStyle
    /// Tells whether the number is here, or only its room because it stands above on its way to another place.
    let showsNumber: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: style.spacing) {
            ReadingNumber(number: String(tempo), style: style)
                .opacity(showsNumber ? 1 : 0)
            Text("BPM")
                .font(.system(size: style.unitSize))
                .foregroundStyle(.mutedInk)
                .fixedSize()
        }
    }
}
