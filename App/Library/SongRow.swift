import PracticeCore
import SwiftUI

/// A song in the list: its title, its length and the number of its fills.
struct SongRow: View {
    /// The title of the song.
    let title: String
    /// What the list tells about the song, or nothing for the song that comes with the app.
    let summary: SongSummary?
    /// Tells whether the song is on the practice screen.
    let isOpen: Bool
    /// Opens the song.
    let open: () async -> Void

    /// The length and the number of fills, such as `5:12, 11 fills`.
    private var facts: String? {
        summary.map { summary in
            let length: Duration = .seconds(summary.duration)
            return "\(length.formatted(.time(pattern: .minuteSecond))), \(summary.fillCount.counting("fill"))"
        }
    }

    var body: some View {
        Button {
            Task { await open() }
        } label: {
            VStack(alignment: .leading, spacing: Theme.smallSpacing) {
                Text(title)
                    .font(.system(size: Theme.TextSize.body, weight: .semibold))
                if let facts: String {
                    Text(facts)
                        .font(.system(size: Theme.TextSize.detail))
                        .foregroundStyle(.mutedInk)
                }
            }
            .frame(maxWidth: .infinity, minHeight: Theme.touchSize, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .listRowBackground(Color.panel)
        .accessibilityAddTraits(isOpen ? .isSelected : [])
    }
}
