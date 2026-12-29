import SwiftUI

/// A plain control that shows all choices for a setting side by side, with a line below the chosen one.
///
/// The first and the last word stand at its edges, so that they line up with what is above and below.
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
                    ChoiceWord(title: choice.title, isChosen: isChosen)
                        .padding(.horizontal, Theme.choicePadding)
                        .frame(height: Theme.touchSize)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isChosen ? .isSelected : [])
            }
        }
        .padding(.horizontal, -Theme.choicePadding)
    }
}
