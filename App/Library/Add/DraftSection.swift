import SongFolder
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
                .buttonStyle(IconButtonStyle(size: Theme.TextSize.button, color: .mutedInk))
            }
            ForEach(SongPart.inOrder, id: \.self) { part in
                DraftFileRow(tray: tray, draft: draft, part: part)
            }
            if draft.hasDrumsTwice {
                remark("The song already has the drums in it, so you will hear them twice.", isFine: false)
            }
            replacement
            state
        } header: {
            if let album: String = draft.album {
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
            Text("It replaces the one in the library. If this is a different song, add its MIDI file.")
                .foregroundStyle(.mutedInk)
        } else if let earlier: EarlierVersion = draft.earlier {
            Toggle(isOn: replacesEarlier) {
                Text("New version of “\(earlier.title)”")
                Text("Keeps your loops and settings.")
            }
            .tint(.mutedInk)
        }
    }

    /// What the app read, or how far it is.
    @ViewBuilder private var state: some View {
        switch draft.state {
        case .failed(let reason):
            Label(reason, systemImage: "exclamationmark.triangle")
                .foregroundStyle(.ink)

        case .reading:
            HStack(spacing: Theme.margin) {
                ProgressView()
                Text("Reading the files")
                    .foregroundStyle(.mutedInk)
            }

        case .ready(let reading):
            ForEach(ImportFindings(reading).list) { finding in
                remark(finding.text, isFine: finding.isFine)
            }
        }
    }

    /// Something that the app found out about the files.
    private func remark(_ text: String, isFine: Bool) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: isFine ? "checkmark" : "questionmark")
                .foregroundStyle(isFine ? .mutedInk : .ink)
        }
    }
}
