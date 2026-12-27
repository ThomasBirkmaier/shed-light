import PhotosUI
import SwiftUI

/// Changes the picture of an album or a song.
struct CoverSection: View {
    /// The measures of the cover in points.
    private enum Metrics {
        static let side: CGFloat = 76
        static let radius: CGFloat = 8
    }

    /// The state of the app.
    let app: AppModel
    /// The album or the song.
    let owner: CoverOwner
    /// What the cover shows now.
    let art: CoverArt

    /// Tells whether the drummer looks for a photo.
    @State private var isChoosingPhoto: Bool = false
    /// Tells whether the drummer looks for a file.
    @State private var isChoosingFile: Bool = false
    /// The photo that the drummer chose last, until the app takes it.
    @State private var photo: PhotosPickerItem?

    /// Tells whether the drummer gave this album or song a picture.
    private var hasPicture: Bool { app.shelf?.library.hasPicture(owner) ?? false }

    var body: some View {
        Section("Cover") {
            Menu {
                Button("From Photos", systemImage: "photo") { isChoosingPhoto = true }
                Button("From Files", systemImage: "folder") { isChoosingFile = true }
                if hasPicture {
                    Button("Remove picture", systemImage: "trash", role: .destructive) {
                        app.removePicture(of: owner)
                    }
                }
            } label: {
                label
            }
            .photosPicker(isPresented: $isChoosingPhoto, selection: $photo, matching: .images)
            .onChange(of: photo) { _, chosen in
                guard let chosen: PhotosPickerItem else {
                    return
                }
                // The drummer can choose the same photo again later.
                photo = nil
                take {
                    guard let picture: Data = try await chosen.loadTransferable(type: Data.self) else {
                        return nil
                    }
                    return await CoverPicture.cut(from: picture)
                }
            }
            .fileImporter(isPresented: $isChoosingFile, allowedContentTypes: [.image]) { result in
                if case .success(let file) = result {
                    take { try await CoverPicture.cut(fromFile: file) }
                }
            }
        }
        .listRowBackground(Color.panel)
    }

    /// The cover and what a tap does.
    private var label: some View {
        HStack(spacing: Theme.margin) {
            CoverView(art: art, side: Metrics.side, radius: Metrics.radius)
            Text(hasPicture ? "Change picture" : "Choose picture")
                .frame(maxWidth: .infinity, alignment: .leading)
            if app.pictureChoices[owner] != nil {
                // A photo that is only in iCloud takes a while.
                ProgressView()
            }
        }
        .contentShape(.rect)
    }

    /// Reads a picture and puts it on the cover, also if the drummer leaves the page in the meantime.
    private func take(_ read: @escaping () async throws -> CoverPicture?) {
        Task { await app.choosePicture(for: owner, read) }
    }
}
