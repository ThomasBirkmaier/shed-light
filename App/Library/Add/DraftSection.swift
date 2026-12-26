import SwiftUI

/// A song that waits: its title and what the app read in its files.
struct DraftSection: View {
    /// The songs that wait.
    let tray: ImportTray
    /// The song.
    @Bindable var draft: ImportDraft

    /// Tells whether the files take the place of those in the library.
    private var replacesEarlier: Binding<Bool> {
        Binding {
            draft.replacesEarlier
        } set: { replacesEarlier in
            Task { await tray.setReplacesEarlier(replacesEarlier, for: draft) }
        }
    }

    var body: some View {
        Section {
            HStack {
                TextField("Title", text: $draft.title)
                    .font(.system(size: Theme.TextSize.title, weight: .semibold))
                Button("Remove \(draft.title)", systemImage: "xmark") {
                    Task { await tray.remove(draft) }
                }
                .labelStyle(.iconOnly)
                .foregroundStyle(.mutedInk)
                .frame(width: Theme.touchSize, height: Theme.touchSize)
                .contentShape(.rect)
                .buttonStyle(.plain)
            }
            VStack(alignment: .leading) {
                ForEach(draft.fileLines, id: \.self) { line in Text(line) }
            }
            .foregroundStyle(.mutedInk)
            if let title: String = draft.swapTitle {
                Button(title) {
                    Task { await tray.swapRecordings(of: draft) }
                }
                .disabled(tray.isBusy)
            }
            replacement
            state
        } header: {
            if let album: String = draft.files.album {
                Text(album)
            }
        }
        .listRowBackground(Color.panel)
    }

    /// Tells which song of the library gets the files, and lets the drummer keep both songs.
    @ViewBuilder private var replacement: some View {
        if tray.replacedSong != nil {
            // The title of the screen names the song already.
        } else if let earlier: EarlierVersion = draft.earlier, draft.keepsScore {
            Text("New recording for “\(earlier.title)”")
            Text("It takes the place of the one in the library. For another song, add its MIDI file.")
                .foregroundStyle(.mutedInk)
        } else if let earlier: EarlierVersion = draft.earlier {
            Toggle(isOn: replacesEarlier) {
                Text("New version of “\(earlier.title)”")
                Text("Your loops and your settings stay.")
            }
            .tint(.success)
        }
    }

    /// What the app read, or how far it is.
    @ViewBuilder private var state: some View {
        switch draft.state {
        case .failed(let reason):
            Label(reason, systemImage: "exclamationmark.triangle")
                .foregroundStyle(.highlight)

        case .reading:
            HStack(spacing: Theme.margin) {
                ProgressView()
                Text("Reading the files")
                    .foregroundStyle(.mutedInk)
            }

        case .ready(let reading):
            ForEach(ImportFindings(reading).list) { finding in
                Label {
                    Text(finding.text)
                } icon: {
                    Image(systemName: finding.isFine ? "checkmark" : "questionmark")
                        .foregroundStyle(finding.isFine ? .success : .highlight)
                }
            }
        }
    }
}
