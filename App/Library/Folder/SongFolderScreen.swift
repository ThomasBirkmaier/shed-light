import PracticeCore
import SongFolder
import SwiftUI

/// Shows what the app takes from its folder in iCloud Drive and what waits there.
struct SongFolderScreen: View {
    /// What the folder is for.
    private static let purpose: String = """
        Put the recording of a song and its MIDI file, both with the same name, into the folder \(CloudFolder.name) in \
        iCloud Drive. While the app is open, it adds the song and keeps it up to date. While a song plays, new files \
        wait until it stops.

        The album comes from the tags of the recording, or from the folder that a song lies in.
        """
    /// What helps if a file does not arrive, because only iCloud knows how far it is.
    private static let help: String = """
        Wait until your Mac has uploaded the files, and keep the app open. If nothing arrives, open the folder in the \
        Files app and pull down to refresh. iCloud can take longer in Low Power Mode.
        """

    /// The state of the app.
    let app: AppModel

    /// The songs from the folder with keys that no drum map knows.
    @State private var puzzlingSongs: [LibrarySong] = []

    /// The files that are not in the library.
    private var waiting: [WaitingFile] { app.keeper?.waiting ?? [] }

    /// How new songs come into the library, in words.
    private var intake: String {
        if app.keeper?.state == .missing {
            return "iCloud Drive is off"
        }
        return app.keeper?.problem == nil ? "Added automatically" : "Problem"
    }

    var body: some View {
        PlainPage(title: "Folder in iCloud Drive") {
            state
            if !waiting.isEmpty {
                waitingFiles
            }
            if !puzzlingSongs.isEmpty {
                unknownKeys
            }
            if app.keeper?.state == .open {
                GroupLine()
                missingSongs
            }
        }
        .task(id: app.shelf?.library) {
            puzzlingSongs = await app.keeper?.songsWithUnknownKeys() ?? []
        }
    }

    /// How the folder is, and what the drummer has to do if the app cannot use it.
    @ViewBuilder private var state: some View {
        SettingRow(name: "New songs", info: Self.purpose) {
            Text(intake)
                .textSize(Theme.TextSize.choice)
                .foregroundStyle(.mutedInk)
        }
        if app.keeper?.state == .missing {
            note("To turn iCloud Drive on, open the Settings app, tap your name, then iCloud.")
        }
        if let problem: String = app.keeper?.problem {
            note(problem)
        }
    }

    /// The files that are not in the library, with the reasons.
    @ViewBuilder private var waitingFiles: some View {
        GroupHeading(title: "Not in the library")
        ForEach(waiting, id: \.place) { file in
            if app.keeper?.choosable.contains(where: { other in other.place == file.place }) == true {
                NavigationLink(value: LibraryPage.folder(file.place)) { row(for: file, leadsOn: true) }
                    .buttonStyle(.plain)
            } else {
                row(for: file, leadsOn: false)
            }
        }
    }

    /// The songs whose drum map misses some keys.
    @ViewBuilder private var unknownKeys: some View {
        GroupHeading(title: "Songs with unknown MIDI notes")
        ForEach(puzzlingSongs) { song in
            NavigationLink(value: LibraryPage.drumMap(song.id)) {
                WayRow(title: song.title, detail: "Choose drums")
            }
            .buttonStyle(.plain)
        }
    }

    /// What helps if a song is not in the library.
    @ViewBuilder private var missingSongs: some View {
        SettingRow(name: "Is a song missing?", info: Self.help) { EmptyView() }
        SettingRow(
            name: "Deleted songs",
            info: """
                Adds the songs again that you deleted but that are still in the folder. Their loops and settings \
                do not come back.
                """
        ) {
            Button("Bring back") {
                Task { await app.keeper?.takeAllSongs() }
            }
            .buttonStyle(PillButtonStyle(isFilled: false))
        }
    }

    /// A sentence that the drummer has to know now.
    private func note(_ text: String) -> some View {
        Text(text)
            .textSize(Theme.TextSize.detail)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.bottom, Theme.spacing)
    }

    /// A file that is not in the library, with the reason.
    private func row(for file: WaitingFile, leadsOn: Bool) -> some View {
        FileRow(name: file.place.path, detail: file.words, leadsOn: leadsOn)
    }
}
