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
        PlainPage(title: place.fileName) {
            if let file: FolderFile {
                choices(for: file, as: chosenPart ?? file.likelyPart)
            }
        }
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
        if !partners.isEmpty || !library.songs.isEmpty {
            Text("Which song does this file belong to?")
                .textSize(Theme.TextSize.body)
                .foregroundStyle(.mutedInk)
                .padding(.top, Theme.margin)
        }
        if !partners.isEmpty {
            GroupHeading(title: "A new song with")
            ForEach(partners, id: \.place) { partner in
                row(
                    partner.place.path,
                    for: SongChange([part: file, partner.likelyPart: partner], for: nil)
                )
            }
        }
        if partners.isEmpty, library.songs.isEmpty {
            Text(missingPartner(of: file))
                .textSize(Theme.TextSize.body)
                .foregroundStyle(.mutedInk)
                .padding(.vertical, Theme.margin)
        }
        ForEach(library.albums) { album in
            GroupHeading(title: album.name)
            rows(library.songs(album.songs), files: [part: file])
        }
        if !library.singles.isEmpty {
            GroupHeading(title: library.albums.isEmpty ? "Songs" : "Songs without an album")
            rows(library.singles, files: [part: file])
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
        SettingRow(name: "Contains", info: nil) {
            ChoiceControl(
                choices: [
                    Choice(title: "The song", value: SongPart.band),
                    Choice(title: "Only the drums", value: .drums)
                ],
                chosen: chosen
            ) { part in chosenPart = part }
        }
    }

    /// The rows for some songs.
    private func rows(_ songs: [LibrarySong], files: [SongPart: FolderFile]) -> some View {
        LazyVStack(spacing: 0) {
            ForEach(songs) { song in row(song.title, for: SongChange(files, for: song.id)) }
        }
    }

    /// A row that hands the file to a song, which also closes the screen.
    private func row(_ title: String, for decision: SongChange) -> some View {
        Button {
            Task { await app.keeper?.take(decision) }
        } label: {
            HStack(spacing: Theme.spacing) {
                Text(title)
                    .lineLimit(1)
                    // The end of a name often tells the exports of a song apart.
                    .truncationMode(.middle)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "plus")
                    .foregroundStyle(.faintInk)
                    .accessibilityHidden(true)
            }
            .textSize(Theme.TextSize.body)
            .frame(minHeight: Theme.touchSize)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
