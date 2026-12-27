import SwiftUI

extension View {
    /// Shows a row of a list like the rows of the other pages: without a panel, a line or a color of its own.
    ///
    /// Only a list lets a drummer move rows with a finger, so the pages that need this cannot do without one.
    func plainRow() -> some View {
        listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(
                EdgeInsets(top: 0, leading: Theme.screenMargin, bottom: 0, trailing: Theme.screenMargin)
            )
    }

    /// Gives a list the look of the other pages.
    func plainList() -> some View {
        listStyle(.plain)
            .environment(\.defaultMinListRowHeight, Theme.touchSize)
            .scrollContentBackground(.hidden)
            .scrollIndicators(.hidden)
            .background(.stage)
            .foregroundStyle(.ink)
            .limitedTextSize()
    }
}
