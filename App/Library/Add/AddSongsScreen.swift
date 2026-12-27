import SwiftUI
import UniformTypeIdentifiers

/// The screen that takes new songs, or a new version of a song.
///
/// It shows what the app read in the files before they come into the library.
struct AddSongsScreen: View {
    /// What the screen says before the first file of a new song.
    private static let newSongs: (title: String, text: String) = (
        "Choose audio and MIDI files together.",
        """
        The drums can have their own audio file. The app shows what it uses each file for, and you can \
        change that. You can choose several songs at once: files with the same name belong together. \
        A folder becomes an album. You can also add a drum map from Addictive Drums 2.

        The \(CloudFolder.name) folder in iCloud Drive saves you this step: songs you put there are added \
        automatically and stay up to date.
        """
    )
    /// What the screen says before the first file of a new version.
    private static let newVersion: (title: String, text: String) = (
        "Choose the new files: MIDI, song or drums.",
        """
        The files can have any name. Files you do not replace stay, and so do your loops, sections and \
        settings.

        A song from the \(CloudFolder.name) folder in iCloud Drive updates automatically when you export \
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
        PlainPage(title: title) {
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
                        ? "The drum map “\(name)” now applies to all songs."
                        : "The drum map “\(name)” now applies to all other songs. This one has its own."
                )
            }
            ForEach(tray.leftovers, id: \.self) { file in
                note(tray.advice(for: file))
            }
            chooseButton
        }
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
        let words: (title: String, text: String) = tray.replacedSong == nil ? Self.newSongs : Self.newVersion
        return HStack(spacing: 0) {
            Text(words.title)
                .textSize(Theme.TextSize.body)
            InfoButton(name: "Files", text: words.text)
        }
    }

    /// The button that opens the files of the iPhone.
    private var chooseButton: some View {
        HStack(spacing: Theme.margin) {
            Button(chooseTitle) { isChoosing = true }
                .buttonStyle(PillButtonStyle(isFilled: tray.drafts.isEmpty))
            if tray.isBusy {
                ProgressView()
            }
        }
        .padding(.vertical, Theme.spacing)
    }

    /// A remark about the files.
    private func note(_ text: String) -> some View {
        Text(text)
            .textSize(Theme.TextSize.detail)
            .foregroundStyle(.mutedInk)
            .padding(.vertical, Theme.spacing)
    }
}
