import PracticeCore
import SongFolder
import SwiftUI

/// Lets the drummer say which song a file from iCloud Drive belongs to.
struct UnplacedFileScreen: View {
    /// The state of the app.
    let app: AppModel
    /// The place of the file.
    let place: FilePlace

    /// Closes the screen.
    @Environment(\.dismiss)
    private var dismiss: DismissAction

    /// The part that the drummer chose for the file, or nothing as long as its name decides.
    @State private var chosenPart: SongPart?

    /// The songs of the drummer.
    private var library: Library { app.shelf?.library ?? .empty }
    /// The file, or nothing if it has found its song or is gone.
    private var file: FolderFile? { app.keeper?.choosable.first { file in file.place == place } }

    var body: some View {
        List {
            if let file: FolderFile {
                choices(for: file, as: chosenPart ?? file.likelyPart)
            }
        }
        .scrollContentBackground(.hidden)
        .background(.stage)
        .navigationTitle(place.fileName)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: file == nil, initial: true) { _, isGone in
            if isGone {
                dismiss()
            }
        }
    }

    /// The songs that the file can belong to, each of which gets the file with a tap.
    @ViewBuilder
    private func choices(for file: FolderFile, as part: SongPart) -> some View {
        if file.kind == .audio {
            parts(chosen: part)
        }
        let partners: [FolderFile] = app.keeper?.partners(of: file) ?? []
        if !partners.isEmpty {
            Section("New song with") {
                ForEach(partners, id: \.place) { partner in
                    row(
                        partner.place.path,
                        for: SongChange([part: file, partner.likelyPart: partner], for: nil)
                    )
                }
            }
            .listRowBackground(Color.panel)
        }
        if partners.isEmpty, library.songs.isEmpty {
            Section { Text(missingPartner(of: file)) }
                .listRowBackground(Color.panel)
        }
        ForEach(library.albums) { album in
            Section(album.name) { rows(library.songs(album.songs), files: [part: file]) }
        }
        if !library.singles.isEmpty {
            Section("Songs") { rows(library.singles, files: [part: file]) }
        }
    }

    /// Says what helps if there is neither a song nor another file to choose.
    private func missingPartner(of file: FolderFile) -> String {
        file.kind == .midi
            ? "Put the recording of this song in the folder too. The two files then become one song."
            : "Put the MIDI file with the drums of this song in the folder too. The two files then become one song."
    }

    /// The choice between the parts that a recording can hold.
    private func parts(chosen: SongPart) -> some View {
        let choice: Binding<SongPart> = Binding {
            chosen
        } set: { part in
            chosenPart = part
        }
        return Section("This file contains") {
            Picker("This file contains", selection: choice) {
                Text("The song").tag(SongPart.band)
                Text("Only the drums").tag(SongPart.drums)
            }
            .pickerStyle(.segmented)
        }
        .listRowBackground(Color.clear)
    }

    /// The rows for some songs.
    private func rows(_ songs: [LibrarySong], files: [SongPart: FolderFile]) -> some View {
        ForEach(songs) { song in row(song.title, for: SongChange(files, for: song.id)) }
            .listRowBackground(Color.panel)
    }

    /// A row that hands the file to a song, which also closes the screen.
    private func row(_ title: String, for decision: SongChange) -> some View {
        Button {
            Task { await app.keeper?.take(decision) }
        } label: {
            Text(title)
                .frame(maxWidth: .infinity, minHeight: Theme.touchSize, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
