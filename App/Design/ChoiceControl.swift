import SwiftUI

/// A compact control that shows all choices for a setting side by side.
struct ChoiceControl<Value: Hashable>: View {
    /// The choices from left to right.
    let choices: [Choice<Value>]
    /// The value that is chosen.
    let chosen: Value
    /// Takes the value that the drummer chooses.
    let choose: (Value) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(choices, id: \.value) { choice in
                let isChosen: Bool = choice.value == chosen
                Button {
                    choose(choice.value)
                } label: {
                    Text(choice.title)
                        .font(.system(size: Theme.TextSize.choice, weight: isChosen ? .medium : .regular))
                        .foregroundStyle(isChosen ? .ink : .mutedInk)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, Theme.choicePadding)
                        .frame(height: Theme.choiceHeight - Theme.choiceInset - Theme.choiceInset)
                        .background(
                            isChosen ? .controlChosen : .clear,
                            in: .rect(cornerRadius: Theme.choiceRadius - Theme.choiceInset)
                        )
                        .frame(height: Theme.touchSize)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isChosen ? .isSelected : [])
            }
        }
        .padding(.horizontal, Theme.choiceInset)
        .background {
            RoundedRectangle(cornerRadius: Theme.choiceRadius)
                .fill(.control)
                .frame(height: Theme.choiceHeight)
        }
    }
}
