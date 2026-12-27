import SongFolder
import SwiftUI

/// A song that waits: its title and what the app read in its files.
struct DraftSection: View {
    /// The songs that wait.
    let tray: ImportTray
    /// The song.
    @Bindable var draft: ImportDraft

    /// Tells whether the drummer types the title.
    @FocusState private var isTyping: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let album: String = draft.album {
                GroupHeading(title: album)
            }
            HStack(spacing: 0) {
                TextField("Title", text: $draft.title)
                    .textSize(Theme.TextSize.title, weight: .semibold)
                    .frame(minHeight: Theme.touchSize)
                    .focused($isTyping)
                    .modifier(EditLine(isActive: isTyping))
                Button("Remove \(draft.title)", systemImage: "xmark") {
                    Task { await tray.remove(draft) }
                }
                .buttonStyle(IconButtonStyle(size: Theme.TextSize.button, color: .mutedInk))
                // The sign stands at the edge of the page, not the space around it.
                .padding(.trailing, -Theme.margin)
            }
            ForEach(SongPart.inOrder, id: \.self) { part in
                DraftFileRow(tray: tray, draft: draft, part: part)
                    .padding(.vertical, Theme.smallSpacing)
            }
            if draft.hasDrumsTwice {
                remark("The song already has the drums in it, so you will hear them twice.", isFine: false)
            }
            replacement
            state
            GroupLine()
        }
        .textSize(Theme.TextSize.body)
    }

    /// Tells which song of the library gets the files, and lets the drummer keep both songs.
    @ViewBuilder private var replacement: some View {
        if tray.replacedSong != nil {
            // The title of the screen names the song already.
        } else if let earlier: EarlierVersion = draft.earlier, draft.keepsScore {
            remark(
                "This replaces the recording of “\(earlier.title)”. For a different song, add its MIDI file.",
                isFine: false
            )
        } else if let earlier: EarlierVersion = draft.earlier {
            SettingRow(
                name: "“\(earlier.title)” is in the library",
                info: "“Update” keeps your loops and settings for this song. “Keep both” adds a second song."
            ) {
                ChoiceControl(
                    choices: [
                        Choice(title: "Update", value: true), Choice(title: "Keep both", value: false)
                    ],
                    chosen: draft.replacesEarlier
                ) { replacesEarlier in
                    Task { await tray.setReplacesEarlier(replacesEarlier, for: draft) }
                }
            }
        }
    }

    /// What the app read, or how far it is.
    @ViewBuilder private var state: some View {
        switch draft.state {
        case .failed(let reason):
            Label(reason, systemImage: "exclamationmark.triangle")
                .textSize(Theme.TextSize.detail)
                .padding(.vertical, Theme.spacing)

        case .reading:
            HStack(spacing: Theme.margin) {
                ProgressView()
                Text("Reading the files")
                    .foregroundStyle(.mutedInk)
            }
            .frame(minHeight: Theme.touchSize)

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
                .textSize(Theme.TextSize.choice)
        }
        .textSize(Theme.TextSize.detail)
        .foregroundStyle(isFine ? .mutedInk : .ink)
        .padding(.vertical, Theme.smallSpacing)
    }
}
