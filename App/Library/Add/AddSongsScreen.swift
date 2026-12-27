import SwiftUI
import UniformTypeIdentifiers

/// The screen that takes new songs, or a new version of a song.
///
/// It shows what the app read in the files before they come into the library.
struct AddSongsScreen: View {
    /// What the screen says before the first file of a new song.
    private static let newSongs: (title: String, text: String) = (
        "Choose the audio files and the MIDI file of a song together.",
        """
        The drums can have an audio file of their own. The app shows what it takes each file for, and you can \
        change that. You can choose several songs at once: files with the same name belong together. \
        A folder becomes an album. A drum map of Addictive Drums 2 works, too.

        The folder \(CloudFolder.name) in iCloud Drive saves you this step: a song that you put there comes in \
        by itself and stays up to date.
        """
    )
    /// What the screen says before the first file of a new version.
    private static let newVersion: (title: String, text: String) = (
        "Choose the new files: MIDI, song or drums.",
        """
        The files can have any name. What you do not replace stays, and so do your loops, your sections and \
        your settings.

        A song from the folder \(CloudFolder.name) in iCloud Drive takes a new version by itself when you export \
        its files there again.
        """
    )

    /// The state of the app.
    let app: AppModel
    /// The songs that wait.
    let tray: ImportTray

    /// Tells whether the drummer chooses files.
    @State private var isChoosing: Bool = false

    /// The files that the drummer can choose.
    private var types: [UTType] {
        tray.replacedSong == nil ? UTType.songFiles + [.folder] + UTType.drumMaps : UTType.songFiles
    }

    /// The words above the list.
    private var title: String {
        if let song: EarlierVersion = tray.replacedSong {
            return "New version of “\(song.title)”"
        }
        return tray.drafts.count > 1 ? "Add \(tray.drafts.count) songs" : "Add a song"
    }

    /// The words on the main button, which say so if some songs cannot come along.
    private var addTitle: String {
        guard tray.replacedSong == nil else {
            return "Replace and practice"
        }
        let count: Int = tray.ready.count
        return tray.isBusy || count == tray.drafts.count
            ? "Add and practice" : "Add \(count) of \(tray.drafts.count) and practice"
    }

    /// The words on the button that opens the files of the iPhone.
    private var chooseTitle: String {
        tray.drafts.isEmpty
            ? "Choose files" : tray.replacedSong == nil ? "Add more files" : "Choose other files"
    }

    var body: some View {
        List {
            // A file that the drummer has chosen already needs no explanation.
            if tray.drafts.isEmpty, !tray.isBusy {
                introduction
            }
            ForEach(tray.problems, id: \.self, content: note)
            ForEach(tray.drafts) { draft in
                DraftSection(tray: tray, draft: draft)
            }
            if !tray.unknownKeys.isEmpty {
                UnknownKeysSection(tray: tray)
            }
            if let name: String = tray.drumMapName {
                note(
                    tray.replacedSong?.drumMap == nil
                        ? "The drum map “\(name)” now holds for all songs."
                        : "The drum map “\(name)” now holds for all other songs. This one has its own."
                )
            }
            ForEach(tray.leftovers, id: \.self) { file in
                note(tray.advice(for: file))
            }
            chooseButton
        }
        .scrollContentBackground(.hidden)
        .background(.stage)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaBar(edge: .bottom) {
            if !tray.drafts.isEmpty {
                MainButton(title: addTitle) {
                    Task { await app.takeSongs() }
                }
                .disabled(tray.isBusy || tray.ready.isEmpty)
                .scenePadding(.horizontal)
                .padding(.vertical, Theme.spacing)
            }
        }
        .fileImporter(
            isPresented: $isChoosing,
            allowedContentTypes: types,
            allowsMultipleSelection: true
        ) { result in
            if case .success(let files) = result {
                Task { await tray.add(files) }
            }
        }
    }

    /// The explanation for the first song.
    private var introduction: some View {
        Section {
            VStack(alignment: .leading, spacing: Theme.margin) {
                Text(tray.replacedSong == nil ? Self.newSongs.title : Self.newVersion.title)
                    .font(.system(size: Theme.TextSize.title, weight: .semibold))
                Text(tray.replacedSong == nil ? Self.newSongs.text : Self.newVersion.text)
                    .foregroundStyle(.mutedInk)
            }
            .padding(.vertical, Theme.spacing)
        }
        .listRowBackground(Color.panel)
    }

    /// The button that opens the files of the iPhone.
    private var chooseButton: some View {
        Button {
            isChoosing = true
        } label: {
            HStack {
                Label(chooseTitle, systemImage: "folder")
                Spacer()
                if tray.isBusy {
                    ProgressView()
                }
            }
            .frame(minHeight: Theme.touchSize)
        }
        .listRowBackground(Color.panel)
    }

    /// A remark about the files.
    private func note(_ text: String) -> some View {
        Text(text)
            .foregroundStyle(.mutedInk)
            .listRowBackground(Color.panel)
    }
}
