import PracticeCore
import SwiftUI

/// What the library says before the first song.
struct LibraryIntroduction: View {
    /// The largest width of the text in points.
    private static let largestWidth: CGFloat = 520

    /// The state of the app.
    let app: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.margin) {
            Text("Practice your own songs")
                .font(.system(size: Theme.TextSize.title, weight: .semibold))
            Text("A song needs two files: its recording and a MIDI file with the drums.")
                .font(.system(size: Theme.TextSize.body))
                .foregroundStyle(.mutedInk)
            SongFolderHint(app: app)
            MainButton(title: "Add a song") { app.openTray(replacing: nil) }
            LibraryHeading(title: "Try the app")
            Button {
                Task { await app.pick(nil, from: nil) }
            } label: {
                LibraryRow(
                    title: DemoSong.title,
                    detail: "Comes with the app",
                    isDetailUrgent: false,
                    duration: nil
                ) {
                    CoverView(
                        art: app.covers.art(of: nil, in: .empty),
                        side: Theme.coverSide,
                        radius: Theme.coverRadius
                    )
                }
            }
            .buttonStyle(.plain)
        }
        .padding(.top, Theme.margin)
        .frame(maxWidth: Self.largestWidth, alignment: .leading)
    }
}
