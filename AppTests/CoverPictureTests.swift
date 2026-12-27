import CoreGraphics
import Testing
import UIKit

@testable import ShedLight

/// Checks how the app makes covers from the pictures that a drummer chooses.
@Suite("Pictures of the drummer")
struct CoverPictureTests {
    /// The bounds between dark, light and what lies between them, from 0 to 255.
    private enum Shade {
        static let dark: ClosedRange<UInt8> = 0...40
        static let light: ClosedRange<UInt8> = 215...255
    }

    /// Draws a picture with bars of black and white beside each other, the first one at the left.
    ///
    /// - Parameters:
    ///   - bars: The brightness of each bar, from 0 to 1.
    ///   - size: The size of the picture in pixels.
    ///   - orientation: How the camera was held.
    /// - Returns: The content of a photo.
    /// - Throws: An error that fails the test.
    private func photo(_ bars: [CGFloat], size: CGSize, orientation: UIImage.Orientation) throws -> Data {
        let format: UIGraphicsImageRendererFormat = .init()
        format.scale = 1
        let width: CGFloat = size.width / CGFloat(bars.count)
        let image: UIImage = UIGraphicsImageRenderer(size: size, format: format).image { context in
            for (place, shade) in bars.enumerated() {
                UIColor(white: shade, alpha: 1).setFill()
                context.fill(CGRect(x: CGFloat(place) * width, y: 0, width: width, height: size.height))
            }
        }
        let turned: UIImage = .init(
            cgImage: try #require(image.cgImage),
            scale: 1,
            orientation: orientation
        )
        return try #require(turned.jpegData(compressionQuality: 1))
    }

    /// Returns the green of each pixel in a row of a cover, which is as bright as the pixel if that is gray.
    private func brightness(ofRow row: Int, in cover: CGImage) throws -> [UInt8] {
        let bytes: Data = try #require(cover.dataProvider?.data) as Data
        let start: Int = row * cover.bytesPerRow
        let pixelLength: Int = cover.bitsPerPixel / UInt8.bitWidth
        return (0..<cover.width).map { place in bytes[start + place * pixelLength + 1] }
    }

    @Test("[SR-afbc2e/AK-phpv] cuts the middle square out of a wide photo")
    func cutsSquare() async throws {
        let size: CGSize = .init(width: 90, height: 30)
        let photo: Data = try photo([0, 1, 0], size: size, orientation: .up)

        let cover: CGImage = try #require(await CoverPicture.cut(from: photo)?.image.cgImage)

        #expect(cover.width == 30)
        #expect(cover.height == 30)
        // The edge between two bars shines a little into its neighbors.
        #expect(try brightness(ofRow: 0, in: cover).dropFirst().dropLast().allSatisfy(Shade.light.contains))
    }

    @Test("[SR-afbc2e/AK-phpv] turns a photo that the camera took on its side")
    func turnsPhoto() async throws {
        let size: CGSize = .init(width: 120, height: 40)
        // The left side of such a photo is the top of what the drummer saw. The middle holds the third and fourth bar.
        let photo: Data = try photo([1, 1, 0, 1, 0, 0], size: size, orientation: .right)

        let cover: CGImage = try #require(await CoverPicture.cut(from: photo)?.image.cgImage)

        #expect(cover.width == 40)
        #expect(cover.height == 40)
        #expect(try brightness(ofRow: 1, in: cover).allSatisfy(Shade.dark.contains))
        #expect(try brightness(ofRow: cover.height - 2, in: cover).allSatisfy(Shade.light.contains))
    }

    @Test("makes a large photo small enough to keep, and an even smaller picture for the lists")
    func shrinksPhoto() async throws {
        let size: CGSize = .init(width: 4_000, height: 3_000)
        let photo: Data = try photo([0, 1, 0, 1], size: size, orientation: .up)

        let picture: CoverPicture = try #require(await CoverPicture.cut(from: photo))

        #expect(picture.image.size == CGSize(width: 600, height: 600))
        #expect(picture.smallImage.size == CGSize(width: 270, height: 270))
    }

    @Test("puts white paper under a picture without a ground")
    func fillsGround() async throws {
        let size: CGSize = .init(width: 20, height: 20)
        let logo: Data = UIGraphicsImageRenderer(size: size).pngData { _ in
            // Nothing stands on it.
        }

        let cover: CGImage = try #require(await CoverPicture.cut(from: logo)?.image.cgImage)

        #expect(try brightness(ofRow: 0, in: cover).allSatisfy(Shade.light.contains))
    }
}
