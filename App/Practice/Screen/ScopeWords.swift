import PracticeCore
import SwiftUI

/// The three words that say how much of the song repeats: a fill, its section, or the whole song.
///
/// A tap on one of them changes that without a stop.
struct ScopeWords: View {
    /// The measures of the words in points.
    private enum Metrics {
        /// The space at both sides of a word, which belongs to its button.
        static let padding: CGFloat = 11
        /// The line below the chosen word.
        static let lineHeight: CGFloat = 2
        static let lineBottom: CGFloat = 8
        static let wideLineBottom: CGFloat = 7
        /// The size of the number of the bar.
        static let numberSize: CGFloat = 28
        static let numberTracking: CGFloat = -1
        /// The size of the name of the next section.
        static let nameSize: CGFloat = 17
        /// The space between a word and the number beside it.
        static let wordSpacing: CGFloat = 4
    }

    /// What the drummer practices.
    let model: PracticeModel

    /// Tells whether the iPhone lies on its side.
    let isWide: Bool

    /// The words for what the screen shows.
    private var wording: PracticeWording { PracticeWording(session: model.shown) }
    /// How much of the song repeats.
    private var stage: PracticeStage { model.shown.stage }

    var body: some View {
        HStack(spacing: 0) {
            HStack(spacing: 0) {
                if let part: String = wording.smallestPart {
                    word(part, for: wording.smallestStage)
                }
                word(wording.sectionName, for: .section)
                word("Song", for: .song)
            }
            .padding(.leading, -Metrics.padding)
            Spacer(minLength: Theme.spacing)
            if stage == .song {
                status
            }
        }
        .font(.system(size: Theme.TextSize.body))
        .lineLimit(1)
        .frame(height: Theme.touchSize)
    }

    /// The bar that plays, or the section that comes next.
    private var status: some View {
        HStack(alignment: .firstTextBaseline, spacing: Metrics.wordSpacing) {
            switch wording.status {
            case .bar(let number, let count):
                Text("Bar")
                Text(number, format: .number)
                    .font(.system(size: Metrics.numberSize, weight: .medium))
                    .tracking(Metrics.numberTracking)
                    .foregroundStyle(.ink)
                Text("of \(count)")

            case .next(let name):
                Text("next:")
                Text(name)
                    .font(.system(size: Metrics.nameSize, weight: .semibold))
                    .foregroundStyle(.ink)
            }
        }
        .font(.system(size: Theme.TextSize.detail))
        .foregroundStyle(.mutedInk)
        .monospacedDigit()
        .accessibilityElement(children: .combine)
    }

    /// A word that chooses how much of the song repeats.
    private func word(_ title: String, for stage: PracticeStage) -> some View {
        let isChosen: Bool = stage == self.stage
        return Button {
            model.send(.setStage(stage))
        } label: {
            Text(title)
                .fontWeight(isChosen ? .semibold : .regular)
                .foregroundStyle(isChosen ? .ink : .mutedInk)
                .truncationMode(.tail)
                .frame(maxHeight: .infinity)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(isChosen ? .ink : .clear)
                        .frame(height: Metrics.lineHeight)
                        .padding(.bottom, isWide ? Metrics.wideLineBottom : Metrics.lineBottom)
                }
                .padding(.horizontal, Metrics.padding)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}
