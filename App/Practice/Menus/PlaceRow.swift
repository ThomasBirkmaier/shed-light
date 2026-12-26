import SwiftUI

/// A fill or a loop in the list.
struct PlaceRow<Picture: View>: View {
    /// The name of the place.
    let title: String
    /// Where the song has it.
    let place: String
    /// The best tempo so far in percent, or 0.
    let best: Int
    /// Tells whether the drummer practices it.
    let isChosen: Bool
    /// The hits of the place.
    @ViewBuilder let picture: Picture
    /// Practices the place.
    let choose: () -> Void
    /// Takes the place out of the list.
    let remove: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button(action: choose) {
                content
                    .frame(minHeight: PlacesMenu.rowHeight)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isChosen ? .isSelected : [])
            Button("Remove \(title)", systemImage: "xmark", action: remove)
                .labelStyle(.iconOnly)
                .font(.system(size: Theme.TextSize.note))
                .foregroundStyle(.mutedInk)
                .frame(width: Theme.touchSize, height: PlacesMenu.rowHeight)
                .contentShape(.rect)
                .buttonStyle(.plain)
        }
    }

    /// What the row tells about the place.
    private var content: some View {
        HStack(spacing: Theme.margin) {
            picture
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.narrow(Theme.TextSize.button, weight: .bold))
                    .foregroundStyle(isChosen ? .highlight : .ink)
                Text(place)
                    .font(.system(size: Theme.TextSize.note))
                    .foregroundStyle(.mutedInk)
            }
            .lineLimit(1)
            Spacer(minLength: Theme.spacing)
            if best > 0 {
                Text("\(best)%")
                    .font(.narrow(Theme.TextSize.detail, weight: .semibold))
                    .foregroundStyle(.mutedInk)
            }
        }
    }
}
