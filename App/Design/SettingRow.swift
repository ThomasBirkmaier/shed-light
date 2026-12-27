import SwiftUI

/// One setting in a line: its name at the left and its control at the right.
struct SettingRow<Control: View>: View {
    /// How far the control reaches into the space below a name that stands above it, in points.
    private let overlap: CGFloat = 12

    /// The name of the setting.
    let name: String
    /// What a drummer can read about the setting on request, or nothing if its name says it all.
    let info: String?
    /// What changes the setting.
    @ViewBuilder let control: Control

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) {
                title
                    .lineLimit(1)
                Spacer(minLength: Theme.spacing)
                control
            }
            // A long name, such as one with the title of a song, needs more than one line.
            VStack(alignment: .leading, spacing: -overlap) {
                title
                control
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .frame(minHeight: Theme.touchSize)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(name)
    }

    /// The name of the setting.
    private var title: some View {
        HStack(spacing: 0) {
            Text(name)
                .textSize(Theme.TextSize.body)
            if let info: String {
                InfoButton(name: name, text: info)
            }
        }
        .frame(minHeight: Theme.touchSize)
    }
}
