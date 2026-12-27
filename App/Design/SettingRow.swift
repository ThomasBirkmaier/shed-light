import SwiftUI

/// One setting in a line: its name at the left and its control at the right.
struct SettingRow<Control: View>: View {
    /// The name of the setting.
    let name: String
    /// What changes the setting.
    @ViewBuilder let control: Control

    var body: some View {
        VStack(spacing: 0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Theme.spacing) {
                    title
                    Spacer(minLength: Theme.spacing)
                    control
                }
                VStack(alignment: .leading, spacing: 0) {
                    title.padding(.top, Theme.spacing)
                    control
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: Theme.touchSize)
            .accessibilityElement(children: .contain)
            .accessibilityLabel(name)
            Divider()
        }
    }

    /// The name of the setting.
    private var title: some View {
        Text(name)
            .font(.system(size: Theme.TextSize.body))
            .lineLimit(1)
            .fixedSize()
    }
}
