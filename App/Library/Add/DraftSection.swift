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
            Text(files)
                .foregroundStyle(.mutedInk)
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
            state
        } header: {
            if let album: String = draft.files.album {
                Text(album)
            }
        }
        .listRowBackground(Color.panel)
    }

    /// The names of the files.
    private var files: String {
        let midi: String = draft.files.midi.lastPathComponent
        if let audio: String = draft.files.audio?.lastPathComponent, draft.keepsScore {
            return "\(audio) with the MIDI file of “\(draft.earlier?.title ?? draft.title)” in the library"
        }
        if let audio: String = draft.files.audio?.lastPathComponent {
            return "\(audio) and \(midi)"
        }
        return draft.audio == nil
            ? "\(midi), without audio: the app plays only the click"
            : "\(midi) with the audio that is in the library"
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
