import SwiftUI

/// A setting in a line whose choices are too many to stand side by side: a tap anywhere on it opens them.
struct MenuRow<Choices: View>: View {
    /// The name of the setting.
    let name: String
    /// What is chosen now.
    let value: String
    /// The choices.
    @ViewBuilder let choices: Choices

    var body: some View {
        Menu {
            choices
        } label: {
            HStack(spacing: Theme.spacing) {
                Text(name)
                    .textSize(Theme.TextSize.body)
                Spacer(minLength: Theme.spacing)
                Text(value)
                    .textSize(Theme.TextSize.choice)
                    .foregroundStyle(.mutedInk)
                MenuSign()
            }
            .lineLimit(1)
            .frame(minHeight: Theme.touchSize)
            .contentShape(.rect)
        }
        .foregroundStyle(.ink)
        .accessibilityLabel(name)
        .accessibilityValue(value)
    }
}
