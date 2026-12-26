import PracticeCore
import SwiftUI
import UniformTypeIdentifiers

/// The screen that takes new songs: it shows what the app read in the files before they come into the library.
struct AddSongsScreen: View {
    /// The files that the drummer can choose.
    private static let types: [UTType] = [.midi, .audio, .folder] + UTType.drumMaps

    /// The state of the app.
    let app: AppModel
    /// The songs that wait.
    let tray: ImportTray

    /// Tells whether the drummer chooses files.
    @State private var isChoosing: Bool = false

    /// The words on the main button, which say so if some songs cannot come along.
    private var addTitle: String {
        let count: Int = tray.ready.count
        return tray.isBusy || count == tray.drafts.count
            ? "Add and practice" : "Add \(count) of \(tray.drafts.count) and practice"
    }

    var body: some View {
        List {
            if tray.drafts.isEmpty {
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
                note("The drum map “\(name)” now holds for all songs.")
            }
            ForEach(tray.leftovers, id: \.self) { file in
                note("“\(file.name)” has no MIDI file yet. Please add the one that belongs to it.")
            }
            chooseButton
        }
        .scrollContentBackground(.hidden)
        .background(.stage)
        .navigationTitle(tray.drafts.count > 1 ? "Add \(tray.drafts.count) songs" : "Add a song")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            if !tray.drafts.isEmpty {
                MainButton(title: addTitle) {
                    Task { await app.takeSongs() }
                }
                .disabled(tray.isBusy || tray.ready.isEmpty)
                .padding(.horizontal, Theme.margin)
                .padding(.bottom, Theme.spacing)
            }
        }
        .fileImporter(
            isPresented: $isChoosing,
            allowedContentTypes: Self.types,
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
                Text("Choose the audio file and the MIDI file of a song together.")
                    .font(.narrow(Theme.TextSize.title, weight: .bold))
                Text(
                    """
                    You can choose several songs at once: files with the same name belong together. \
                    A folder becomes an album. A drum map of Addictive Drums 2 works, too.

                    AirDrop also works: send the files to this iPhone and open them with ShedLoop.
                    """
                )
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
                Label(tray.drafts.isEmpty ? "Choose files" : "Add more files", systemImage: "folder")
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
