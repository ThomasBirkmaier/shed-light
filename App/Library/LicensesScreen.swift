import AudioEngine
import SwiftUI

/// The notices of the libraries that the app contains, as their licenses ask for.
struct LicensesScreen: View {
    var body: some View {
        List(ThirdPartyComponent.all, id: \.self) { component in
            Section("\(component.name) \(component.version)") {
                Text(component.license)
                    .font(.footnote)
                    .foregroundStyle(.mutedInk)
                    .textSelection(.enabled)
            }
            .listRowBackground(Color.panel)
        }
        .scrollContentBackground(.hidden)
        .background(.stage)
        .navigationTitle("Licenses")
        .navigationBarTitleDisplayMode(.inline)
    }
}
