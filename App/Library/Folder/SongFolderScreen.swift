import PracticeCore
import SongFolder
import SwiftUI

/// Shows what the app takes from its folder in iCloud Drive and what waits there.
struct SongFolderScreen: View {
    /// The state of the app.
    let app: AppModel

    /// The songs from the folder with keys that no drum map knows.
    @State private var puzzlingSongs: [LibrarySong] = []

    /// The files that are not in the library.
    private var waiting: [WaitingFile] { app.keeper?.waiting ?? [] }

    /// Explains the folder, or how to get it.
    private var explanation: String {
        app.keeper?.state == .missing
            ? "iCloud Drive is off. Turn it on in the Settings app, under your name and then iCloud. ShedLight then "
                + "shows a folder of its own there, takes your songs from it and keeps them up to date."
            : "While ShedLight is open, it takes the songs in its folder in iCloud Drive and keeps them up to date. "
                + "The album of a song comes from the tags of its recording, or from the folder that you put it into. "
                + "While a song plays, new files wait until it stops."
    }

    var body: some View {
        List {
            Section { Text(explanation) }
                .listRowBackground(Color.panel)
            if let problem: String = app.keeper?.problem {
                Section("Problem") { Text(problem) }
                    .listRowBackground(Color.panel)
            }
            if !waiting.isEmpty {
                waitingFiles
            }
            if !puzzlingSongs.isEmpty {
                unknownKeys
            }
            if app.keeper?.state == .open {
                missingSongs
                returnOfSongs
            }
        }
        .scrollContentBackground(.hidden)
        .background(.stage)
        .navigationTitle("Folder in iCloud Drive")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: app.shelf?.library) {
            puzzlingSongs = await app.keeper?.songsWithUnknownKeys() ?? []
        }
    }

    /// The files that are not in the library, with the reasons.
    private var waitingFiles: some View {
        Section("Waiting files") {
            ForEach(waiting, id: \.place) { file in
                if app.keeper?.choosable.contains(where: { other in other.place == file.place }) == true {
                    NavigationLink(value: LibraryPage.folder(file.place)) { row(for: file) }
                } else {
                    row(for: file)
                }
            }
        }
        .listRowBackground(Color.panel)
    }

    /// The songs whose drum map misses some keys.
    private var unknownKeys: some View {
        Section {
            ForEach(puzzlingSongs) { song in
                NavigationLink(song.title, value: LibraryPage.drumMap(song.id))
                    .frame(minHeight: Theme.touchSize)
            }
        } header: {
            Text("Keys without a drum")
        } footer: {
            Text("The app does not know which drums these keys play.")
        }
        .listRowBackground(Color.panel)
    }

    /// Says what helps if a file does not arrive, because only iCloud knows how far it is.
    private var missingSongs: some View {
        Section("A song is missing") {
            Text(
                "Wait on your Mac until iCloud has uploaded its files, and keep ShedLight open. If nothing comes, open "
                    + "the folder in the Files app and pull the list down. iCloud can take longer in Low Power Mode."
            )
        }
        .listRowBackground(Color.panel)
    }

    /// Brings back what the drummer has deleted.
    private var returnOfSongs: some View {
        Section {
            Button("Bring back deleted songs", systemImage: "arrow.counterclockwise") {
                Task { await app.keeper?.takeAllSongs() }
            }
            .frame(minHeight: Theme.touchSize)
        } footer: {
            Text("The app takes all songs of the folder again that are not in the library.")
        }
        .listRowBackground(Color.panel)
    }

    /// A file that is not in the library, with the reason.
    private func row(for file: WaitingFile) -> some View {
        VStack(alignment: .leading) {
            Text(file.place.path)
            Text(file.words)
                .foregroundStyle(.mutedInk)
        }
        .frame(minHeight: Theme.touchSize)
    }
}
