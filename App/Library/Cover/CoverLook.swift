/// The colors of a cover, so that the albums look different from each other.
enum CoverLook {
    case dark
    case gray
    case pale

    /// The looks of the albums from the first one on; neighbors differ as much as they can.
    private static let order: [Self] = [.pale, .dark, .gray]

    /// Chooses the look by the place of an album in the library, or the usual one for a song without an album.
    init(ofAlbumAt index: Int?) {
        self = index.map { index in Self.order[index % Self.order.count] } ?? .pale
    }
}
