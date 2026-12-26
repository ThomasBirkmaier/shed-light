import SwiftUI

/// The loudness that a finger holds, at the place of the tempo: the hand never covers it there.
struct LevelDisplay: View {
    /// The number that keeps the room for all usual ones, so that the name beside it does not move.
    private static let room: String = "00"

    /// The loudness.
    let reading: LevelReading
    /// The measures.
    let style: ReadingStyle

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: style.spacing) {
            ZStack(alignment: .leadingFirstTextBaseline) {
                percentage(of: Self.room)
                    .hidden()
                percentage(of: reading.number)
            }
            unit(reading.name)
        }
        .foregroundStyle(reading.isMuted ? .mutedRed : .ink)
    }

    /// The number with its sign.
    private func percentage(of number: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: -style.tracking) {
            ReadingNumber(number: number, style: style)
            unit("%")
        }
    }

    /// Words in the size of the unit.
    private func unit(_ text: String) -> some View {
        Text(text)
            .font(.system(size: style.unitSize))
            .foregroundStyle(reading.isMuted ? .mutedRed : .mutedInk)
            .fixedSize()
    }
}
