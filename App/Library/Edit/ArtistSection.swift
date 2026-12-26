import PracticeCore
import SwiftUI

/// Changes the artist of a song or an album.
struct ArtistSection: View {
    /// The songs, albums and playlists.
    let library: Library
    /// The present artist, or nothing.
    let artist: String?
    /// Tells whether there can be none; a song on an album has at least the artist of the album.
    let allowsNone: Bool
    /// Takes the new artist, or nothing for none.
    let choose: (String?) -> Void

    /// The artist in the list of all.
    private var chosen: Binding<String?> {
        Binding {
            library.knownArtist(artist)
        } set: { name in
            choose(name)
        }
    }

    var body: some View {
        Section("Artist") {
            Picker("Artist", selection: chosen) {
                if allowsNone {
                    Text("None").tag(String?.none)
                }
                ForEach(library.artistsByName, id: \.self) { name in
                    Text(name).tag(String?.some(name))
                }
            }
            NewNameRow(title: "New artist") { name in choose(name) }
        }
        .listRowBackground(Color.panel)
    }
}
