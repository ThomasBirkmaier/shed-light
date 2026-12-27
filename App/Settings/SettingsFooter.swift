import SwiftUI

/// The small print of the settings: help, privacy, licenses, and the version of the app.
struct SettingsFooter: View {
    /// The space between two links in points.
    private static let linkSpace: CGFloat = 20
    /// The size of the sign for a page on the web in points.
    private static let signSize: CGFloat = 9
    /// The space above the links in points.
    private static let space: CGFloat = 10
    /// The number of milliseconds in a second.
    private static let milliseconds: Double = 1_000

    /// The state of the app.
    let app: AppModel

    /// Tells whether the page shows how smoothly the notes run.
    @State private var showsQuality: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Self.linkSpace) {
                webLink("Support", to: WebPage.support)
                webLink("Privacy policy", to: WebPage.privacy)
                NavigationLink(value: LibraryPage.licenses) { word("Licenses") }
            }
            build
        }
        .buttonStyle(.plain)
        .textSize(Theme.TextSize.choice)
        .foregroundStyle(.mutedInk)
        .padding(.top, Self.space)
    }

    /// The version of the app; a tap shows how smoothly the notes run.
    @ViewBuilder private var build: some View {
        Button {
            showsQuality.toggle()
        } label: {
            word("ShedLight, \(InstalledBuild(bundle: .main).words)")
        }
        .accessibilityHint("Shows how smoothly the notes move")
        if showsQuality, let practice: PracticeModel = app.practice {
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                word(quality(of: practice.frames))
            }
        }
    }

    /// A link to a page on the web.
    @ViewBuilder
    private func webLink(_ title: String, to page: URL?) -> some View {
        if let page: URL {
            Link(destination: page) {
                HStack(spacing: Theme.smallSpacing) {
                    word(title)
                    Image(systemName: "arrow.up.right")
                        .textSize(Self.signSize)
                        .foregroundStyle(.faintInk)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    /// Some small words with enough room for a finger.
    private func word(_ text: String) -> some View {
        Text(text)
            .frame(minHeight: Theme.touchSize)
            .contentShape(.rect)
    }

    /// Returns how smoothly the notes ran and how far the app moves them for the sound.
    private func quality(of frames: FrameMeter) -> String {
        let delay: Int = .init(((app.studio?.delay ?? 0) * Self.milliseconds).rounded())
        return """
            Notes: \(Int(frames.framesPerSecond.rounded())) frames per second, \(frames.lateCount) of \
            \(frames.frameCount) late. Sound delay: \(delay) ms.
            """
    }
}
