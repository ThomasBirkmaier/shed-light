import Notation
import SwiftUI

/// Chooses the way in which the notes are drawn, by small pictures of them.
struct StyleControl: View {
    /// The measures in points unless a comment says otherwise.
    private enum Metrics {
        static let columnSpace: CGFloat = 16
        static let pictureSpace: CGFloat = 2
        static let radius: CGFloat = 8
        /// The opacity of the pictures that are not chosen.
        static let restingOpacity: Double = 0.55
    }

    /// The style that is chosen.
    let chosen: NotationStyle
    /// Takes the style that the drummer chooses.
    let choose: (NotationStyle) -> Void

    var body: some View {
        HStack(alignment: .bottom, spacing: Metrics.columnSpace) {
            ForEach(NotationStyle.allCases, id: \.self) { style in
                let isChosen: Bool = style == chosen
                Button {
                    choose(style)
                } label: {
                    VStack(spacing: Metrics.pictureSpace) {
                        StylePreview(style: style)
                            .clipShape(.rect(cornerRadius: Metrics.radius))
                            .opacity(isChosen ? 1 : Metrics.restingOpacity)
                        ChoiceWord(title: style.rawValue, isChosen: isChosen)
                            .frame(height: Theme.touchSize)
                    }
                    .frame(minWidth: 0, maxWidth: .infinity)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isChosen ? .isSelected : [])
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Style of the notes")
    }
}
