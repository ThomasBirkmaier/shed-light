import PracticeCore
import SwiftUI

/// A song in the list: its title, its length, and how far the drummer is.
struct SongRow: View {
    /// The height of the line that shows the progress.
    private static let lineHeight: CGFloat = 3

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
            HStack(spacing: Theme.margin) {
                VStack(alignment: .leading, spacing: Theme.smallSpacing) {
                    Text(title)
                        .font(.narrow(Theme.TextSize.button, weight: .bold))
                        .foregroundStyle(isOpen ? .highlight : .ink)
                    if let facts: String {
                        Text(facts)
                            .font(.system(size: Theme.TextSize.note))
                            .foregroundStyle(.mutedInk)
                    }
                    if let progress: Int = summary?.progress, progress > 0 {
                        ProgressView(value: Double(progress), total: Double(Tempo.original))
                            .tint(.success)
                            .frame(height: Self.lineHeight)
                    }
                }
                if let progress: Int = summary?.progress, progress > 0 {
                    Text("fills at \(progress)%")
                        .font(.narrow(Theme.TextSize.detail, weight: .semibold))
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
