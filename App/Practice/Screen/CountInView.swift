import SwiftUI

/// The beats of a count-in, of which those that have sounded are light.
struct CountInView: View {
    /// The largest width of a beat in points.
    private static let largestWidth: CGFloat = 96
    /// The size of a number.
    private static let numberSize: CGFloat = 32

    /// The beat that sounds.
    let countIn: CountIn

    var body: some View {
        HStack(spacing: Theme.spacing) {
            ForEach(1...max(countIn.beatCount, 1), id: \.self) { beat in
                let hasSounded: Bool = beat <= countIn.beat
                Text(beat, format: .number)
                    .font(.narrow(Self.numberSize, weight: .heavy))
                    .foregroundStyle(hasSounded ? .stage : .mutedInk)
                    .frame(maxWidth: Self.largestWidth, maxHeight: .infinity)
                    .background(hasSounded ? .ink : .panel, in: .rect(cornerRadius: Theme.smallRadius))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Count-in, beat \(countIn.beat) of \(countIn.beatCount)")
    }
}
