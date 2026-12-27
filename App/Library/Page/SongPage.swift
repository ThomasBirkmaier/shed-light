import PracticeCore
import SwiftUI

/// The page of a song: its files, and how its notes lie against the recording.
struct SongPage: View {
    /// The measures of the page in points.
    private enum Metrics {
        static let columnSpace: CGFloat = 40
        static let coverSide: CGFloat = 76
        static let coverRadius: CGFloat = 8
        static let titleTracking: CGFloat = -0.8
        static let headSpace: CGFloat = 16
    }

    /// The state of the app.
    let app: AppModel
    /// The song.
    let song: LibrarySong
    /// Shows a page of the library.
    let open: (LibraryPage) -> Void

    /// Tells whether the page is on the screen and no other page covers it.
    @State private var isOnScreen: Bool = false
    /// Tells whether the iPhone lies on its side.
    @Environment(\.verticalSizeClass)
    private var verticalSizeClass: UserInterfaceSizeClass?

    /// The songs, albums and playlists.
    private var library: Library { app.shelf?.library ?? .empty }

    /// The artist, the album and the length.
    private var detail: String {
        let length: String = Duration.seconds(song.summary.duration)
            .formatted(.time(pattern: .minuteSecond))
        return [library.origin(of: song.id, besides: nil), length].compactMap(\.self).joined(separator: ", ")
    }

    /// The song on the screen, once it is this one.
    private var practice: PracticeModel? {
        app.settings.openSong == song.id && app.openingSong == nil ? app.practice : nil
    }

    /// The song on the screen, if it has a recording to compare its notes with.
    private var comparable: PracticeModel? {
        practice.flatMap { open in open.session.song.placement.source == .unmeasured ? nil : open }
    }

    /// Puts the files beside the picture on an iPhone on its side, and above it otherwise.
    private var layout: AnyLayout {
        verticalSizeClass == .compact
            ? AnyLayout(HStackLayout(alignment: .top, spacing: Metrics.columnSpace))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
    }

    var body: some View {
        ScrollView {
            // One structure for both ways to hold the iPhone keeps the picture and an open choice of files.
            layout {
                about
                    .frame(maxWidth: .infinity, alignment: .leading)
                match
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, Theme.screenMargin)
        }
        .modifier(LibraryPageLook())
        .overlay {
            if let practice: PracticeModel {
                ValueBubble(model: practice.bubble, isWide: verticalSizeClass == .compact)
            }
        }
        .navigationTitle(song.title)
        .navigationBarTitleDisplayMode(.inline)
        // The title stands large on the page already.
        .toolbar(removing: .title)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { open(.songEditor(song.id)) }
            }
        }
        .task {
            await app.openBehindLibrary(song.id)
        }
        .onAppear { isOnScreen = true }
        .onChange(of: isOnScreen && comparable != nil) { _, isMatching in app.isMatching = isMatching }
        .onDisappear {
            isOnScreen = false
            app.isMatching = false
        }
    }

    /// The cover, the title and the files.
    private var about: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Metrics.headSpace) {
                CoverView(
                    art: app.covers.art(of: song.id, in: library),
                    side: Metrics.coverSide,
                    radius: Metrics.coverRadius
                )
                VStack(alignment: .leading, spacing: 0) {
                    Text(song.title)
                        .font(.system(size: Theme.TextSize.song, weight: .semibold))
                        .tracking(Metrics.titleTracking)
                        .accessibilityAddTraits(.isHeader)
                    Text(detail)
                        .font(.system(size: Theme.TextSize.body))
                        .monospacedDigit()
                        .foregroundStyle(.mutedInk)
                }
            }
            LibraryHeading(title: "Files")
            SongFileList(app: app, song: song)
            if let practice: PracticeModel, practice.session.song.placement.source != .unmeasured {
                GainSection(practice: practice)
            }
        }
    }

    /// How the notes lie against the recording, once the song is ready.
    private var match: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let comparable: PracticeModel {
                MatchSection(app: app, song: song, practice: comparable)
                    // Another version of the song gets a picture of its own.
                    .id(ObjectIdentifier(comparable))
            } else if practice == nil, app.openingSong != nil {
                LateProgress(isBusy: true) { Color.clear }
                    .frame(maxWidth: .infinity, minHeight: MatchSection.height)
            }
        }
    }
}
