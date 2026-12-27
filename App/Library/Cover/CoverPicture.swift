import UIKit

/// A picture that stands on the cover of an album or a song: a square in two sizes.
nonisolated struct CoverPicture: Equatable, Sendable {
    /// The side in pixels of the picture for lists.
    private static let smallSide: CGFloat = 270

    /// The file of the picture.
    let file: Data
    /// The picture for a page and for the shelf with the albums.
    let image: UIImage
    /// The picture for a list, ready to draw, so that a list with many of them scrolls smoothly.
    let smallImage: UIImage

    /// Reads the file of a cover, or returns nothing if it is damaged.
    init?(file: Data) {
        let smallSize: CGSize = .init(width: Self.smallSide, height: Self.smallSide)
        guard let large: UIImage = .init(data: file),
            let small: UIImage = large.preparingThumbnail(of: smallSize)
        else {
            return nil
        }
        self.file = file
        image = large
        smallImage = small
    }

    /// Two pictures are the same if their files are; copies of one picture need no look at the files.
    static func == (first: Self, second: Self) -> Bool {
        first.image === second.image || first.file == second.file
    }
}
