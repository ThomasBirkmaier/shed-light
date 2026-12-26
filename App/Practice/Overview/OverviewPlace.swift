import PracticeCore
import SwiftUI

/// Says which bars are marked in the overview, with the button that takes the mark away.
struct OverviewPlace: View {
    /// What the drummer practices.
    let model: PracticeModel
    /// The state of the overview.
    let overview: OverviewModel

    /// The words for the marked bars.
    private var words: Notice? {
        overview.selection.map { bars in PracticeWording(session: model.session).notice(forBars: bars) }
    }

    var body: some View {
        HStack(spacing: Theme.spacing) {
            Text(words?.title ?? "Drag over bars to mark them")
                .font(.narrow(Theme.TextSize.detail, weight: words == nil ? .semibold : .heavy))
                .foregroundStyle(words == nil ? .mutedInk : .ink)
            if let detail: String = words?.detail {
                Text(detail)
                    .font(.narrow(Theme.TextSize.detail, weight: .semibold))
                    .foregroundStyle(.mutedInk)
            }
            Spacer(minLength: 0)
            if words != nil {
                Button("Back to the whole song", systemImage: "xmark") { model.closeLoop() }
                    .labelStyle(.iconOnly)
                    .font(.system(size: Theme.TextSize.detail))
                    .foregroundStyle(.mutedInk)
                    .frame(width: Theme.touchSize, height: Theme.touchSize)
                    .contentShape(.rect)
                    .buttonStyle(.plain)
            }
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, minHeight: Theme.touchSize, alignment: .leading)
    }
}
