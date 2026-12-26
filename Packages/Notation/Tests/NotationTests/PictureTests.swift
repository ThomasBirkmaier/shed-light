// On Linux, everything that this file uses lies in a part of Foundation, which iOS does not know by its name.
import Foundation // swiftlint:disable:this unused_import
import Testing

@testable import Notation

/// Compares whole pictures with the ones that were looked at and approved.
///
/// Run the tests with the environment variable `RECORD_PICTURES` set to `1` to replace the approved
/// pictures by the present ones, and look at every change before you commit it.
@Suite
struct PictureTests {
    /// Whether the present pictures replace the approved ones.
    private static let isRecording: Bool = ProcessInfo.processInfo.environment["RECORD_PICTURES"] == "1"

    /// Compares a picture with the approved one, or replaces it.
    private static func differs(_ text: String, from name: String) throws -> Bool {
        let folder = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "Pictures")
        let file = folder.appending(path: "\(name.lowercased().replacing(" ", with: "-")).svg")
        if isRecording {
            try text.write(to: file, atomically: true, encoding: .utf8)
        }
        return PictureDifference(between: text, and: try String(contentsOf: file, encoding: .utf8)) != nil
    }

    @Test(arguments: NotationStyle.allCases, Scene.allCases)
    func `draws the stage as approved`(style: NotationStyle, scene: Scene) throws {
        let layout = StageLayout(
            excerpt: scene.excerpt,
            score: SampleSong.song.score,
            stage: scene.stage,
            style: style
        )
        let picture = StagePicture(layout: layout, stage: scene.stage, style: style, position: scene.position)

        #expect(try !Self.differs(picture.text, from: "\(style.rawValue) \(scene.rawValue)"))
    }

    @Test
    func `draws the order of the bars as approved`() throws {
        let stage = Scene.songOnItsSide.stage
        let song = SampleSong.song
        let picture = StagePicture(
            layout: song.layout(of: song.range, visibility: .order, stage: stage),
            stage: stage,
            style: .blocks,
            position: Scene.fillUpright.position
        )

        #expect(try !Self.differs(picture.text, from: "Order of the bars"))
    }

    /// Bars with their numbers, with the colors of the drums, and with dashes only.
    @Test("[SR-c9317b/AK-m345] draws the bars of the overview as approved", arguments: [100, 56, 16])
    func overview(width: Int) throws {
        let height = Double(width) * 0.7
        let thumbnails = BarThumbnail.all(
            of: SampleSong.song.measures,
            score: SampleSong.song.score,
            fills: SampleSong.song.fills
        )
        var picture = VectorPicture(width: Double(width), height: height * Double(thumbnails.count))
        for (index, thumbnail) in thumbnails.enumerated() {
            let marks = thumbnail.marks(width: Double(width), height: height, number: index + 1)
            picture.draw(marks, top: Double(index) * height, opacity: 1, visible: nil)
        }

        #expect(try !Self.differs(picture.text, from: "Overview with bars of \(width) points"))
    }
}
