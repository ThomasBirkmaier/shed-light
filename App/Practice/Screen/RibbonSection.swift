import PracticeCore
import SwiftUI

/// One section on the song line.
struct RibbonSection: View {
    /// The height of the mark for a fill in points.
    private static let fillHeight: CGFloat = 3
    /// The smallest width of the mark for a fill.
    private static let narrowestFill: CGFloat = 3
    /// The number of letters that stand for a name of one word.
    private static let shortLength: Int = 2
    /// The share of its color that a section shows while another one plays.
    private static let restingShare: Double = 0.24
    /// The share of its color that a section shows while it plays.
    private static let playingShare: Double = 0.78

    /// The section.
    let section: PracticeCore.Section
    /// The name of the section.
    let name: String
    /// The parts of the section that its fills cover, from 0 to 1.
    let fills: [ClosedRange<CGFloat>]
    /// Tells whether the section plays.
    let isPlaying: Bool
    /// What a tap does.
    let action: () -> Void

    /// The name in two letters, for a section with little room.
    private var shortName: String {
        let words: [Substring] = name.split(separator: " ")
        guard let first: Substring = words.first, words.count > 1, let last: Substring = words.last else {
            return String(name.prefix(Self.shortLength))
        }
        return String(first.prefix(1) + (last.allSatisfy(\.isNumber) ? last : last.prefix(1)))
    }

    var body: some View {
        Button(action: action) {
            ViewThatFits(in: .horizontal) {
                Text(name)
                Text(shortName)
                Color.clear
            }
            .font(.narrow(Theme.TextSize.ribbon, weight: isPlaying ? .heavy : .semibold))
            .foregroundStyle(isPlaying ? .ink : .mutedInk)
            .lineLimit(1)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { ground }
            .clipShape(.rect(cornerRadius: Theme.smallRadius))
            .contentShape(.rect.inset(by: -Theme.spacing))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(name), \(section.bars.count) bars")
    }

    /// The color of the section and the marks of its fills.
    private var ground: some View {
        let share: Double = isPlaying ? Self.playingShare : Self.restingShare
        return Color.stage.mix(with: (section.groove?.color ?? .grooveGray), by: share)
            .overlay {
                GeometryReader { geometry in
                    ForEach(Array(fills.enumerated()), id: \.offset) { _, fill in
                        let width: CGFloat = (fill.upperBound - fill.lowerBound) * geometry.size.width
                        Rectangle()
                            .fill(.highlight)
                            .frame(width: max(width, Self.narrowestFill), height: Self.fillHeight)
                            .offset(
                                x: fill.lowerBound * geometry.size.width,
                                y: geometry.size.height - Self.fillHeight
                            )
                    }
                }
            }
    }
}
