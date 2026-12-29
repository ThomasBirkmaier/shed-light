import AudioEngine
import SwiftUI

/// The notices of the libraries that the app contains, as their licenses ask for.
struct LicensesScreen: View {
    var body: some View {
        PlainPage(title: "Licenses") {
            ForEach(ThirdPartyComponent.all, id: \.self) { component in
                Text("\(component.name) \(component.version)")
                    .textSize(Theme.TextSize.body, weight: .medium)
                    .padding(.top, Theme.margin)
                    .accessibilityAddTraits(.isHeader)
                Text(component.license)
                    .textSize(Theme.TextSize.choice)
                    .foregroundStyle(.mutedInk)
                    .textSelection(.enabled)
                    .padding(.vertical, Theme.margin)
            }
        }
    }
}
