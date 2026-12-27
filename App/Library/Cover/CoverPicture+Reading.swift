import AVFoundation
import ImageIO
import UIKit

/// Makes covers from the pictures of the drummer and from those in the recordings.
nonisolated extension CoverPicture {
    /// The measures of the file.
    private enum Metrics {
        /// The longest side in pixels, which the largest cover on the finest display needs.
        static let side: CGFloat = 600
        /// The longest side in pixels of a picture before the app cuts its square out.
        static let uncutSide: Int = 1_800
        /// The quality from 0 to 1, at which the eye finds no trace of the compression.
        static let quality: CGFloat = 0.85
    }

    /// Makes a cover from any picture: the square in its middle, without what the camera wrote into the file.
    ///
    /// - Parameter picture: The content of a file, such as a photo.
    /// - Returns: The cover, or nothing if the content is not a picture.
    @concurrent
    static func cut(from picture: Data) async -> Self? {
        // The system reads a large photo in this size right away, and turns it as the camera was held.
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: Metrics.uncutSide
        ]
        guard let source: CGImageSource = CGImageSourceCreateWithData(picture as CFData, nil),
            let image: CGImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else {
            return nil
        }
        let shortSide: CGFloat = .init(min(image.width, image.height))
        let side: CGFloat = min(shortSide, Metrics.side)
        let width: CGFloat = .init(image.width) * side / shortSide
        let height: CGFloat = .init(image.height) * side / shortSide
        let format: UIGraphicsImageRendererFormat = .init()
        format.scale = 1
        format.opaque = true
        format.preferredRange = .standard
        let renderer: UIGraphicsImageRenderer = .init(size: CGSize(width: side, height: side), format: format)
        let file: Data = renderer.jpegData(withCompressionQuality: Metrics.quality) { context in
            // Paper lies under a logo without a ground.
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: side, height: side))
            UIImage(cgImage: image)
                .draw(
                    in: CGRect(x: (side - width).half, y: (side - height).half, width: width, height: height)
                )
        }
        return Self(file: file)
    }

    /// Makes a cover from a file that the drummer chose, or returns nothing if the file is not a picture.
    @concurrent
    static func cut(fromFile file: URL) async throws -> Self? {
        let isGranted: Bool = file.startAccessingSecurityScopedResource()
        defer {
            if isGranted {
                file.stopAccessingSecurityScopedResource()
            }
        }
        var picture: Data = .init()
        try NSFileCoordinator.read(file) { place in picture = try Data(contentsOf: place) }
        return await cut(from: picture)
    }

    /// Reads the file of a cover, or returns nothing if it is damaged.
    @concurrent
    static func read(_ file: Data) async -> Self? { Self(file: file) }

    /// Reads the picture in the tags of a recording, or returns nothing if there is none that the app can read.
    @concurrent
    static func recorded(in recording: URL) async -> Self? {
        guard let items: [AVMetadataItem] = try? await AVURLAsset(url: recording).load(.metadata) else {
            return nil
        }
        let found: [AVMetadataItem] = AVMetadataItem.metadataItems(
            from: items,
            filteredByIdentifier: .commonIdentifierArtwork
        )
        for item: AVMetadataItem in found {
            let picture: Data? = try? await item.load(.dataValue)
            if let picture: Data, let cover: Self = await cut(from: picture) {
                return cover
            }
        }
        return nil
    }
}
