import SwiftUI

/// The first screen: the name of the app and the build that is installed.
struct StartScreen: View {
    /// The space between two lines of the screen, in points.
    private static let lineSpacing: CGFloat = 12

    /// The build that the screen names.
    let build: InstalledBuild

    var body: some View {
        VStack(spacing: Self.lineSpacing) {
            Image(.mark)
                .accessibilityHidden(true)
            Text("ShedLoop")
                .font(.largeTitle.weight(.heavy))
                .foregroundStyle(.ink)
            Text("Version \(build.version ?? "unknown"), build \(build.number ?? "unknown")")
                .font(.body.monospacedDigit())
                .foregroundStyle(.mutedInk)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.stage)
    }
}
