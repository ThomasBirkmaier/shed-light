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

    /// The picture of a scene.
    private static func picture(
        of scene: Scene,
        style: NotationStyle,
        appearance: Appearance
    ) -> StagePicture {
        StagePicture(
            song: SampleSong.song,
            stage: scene.stage,
            style: style,
            window: scene.window(style: style),
            position: scene.position,
            appearance: appearance,
            loop: scene.loop
        )
    }

    @Test(arguments: NotationStyle.allCases, Scene.allCases)
    func `draws the stage as approved`(style: NotationStyle, scene: Scene) throws {
        let picture = Self.picture(of: scene, style: style, appearance: .dark)

        #expect(try !Self.differs(picture.text, from: "\(style.rawValue) \(scene.rawValue)"))
    }

    @Test(arguments: NotationStyle.allCases, [Scene.fillUpright, .songOnItsSide])
    func `[SR-11ca00/AK-yyvr] draws the stage as approved on a light screen`(
        style: NotationStyle, scene: Scene
    ) throws {
        let picture = Self.picture(of: scene, style: style, appearance: .light)

        #expect(try !Self.differs(picture.text, from: "\(style.rawValue) \(scene.rawValue) light"))
    }

    @Test
    func `draws the order of the bars as approved`() throws {
        let picture = StagePicture(
            song: SampleSong.song,
            stage: Scene.songOnItsSide.stage,
            style: .blocks,
            window: Scene.songOnItsSide.window(style: .blocks),
            position: Scene.fillUpright.position,
            visibility: .order
        )

        #expect(try !Self.differs(picture.text, from: "Order of the bars"))
    }

    @Test("[SR-c9317b/AK-m345] draws the song in miniature as approved", arguments: [Appearance.dark, .light])
    func miniature(appearance: Appearance) throws {
        let song = SampleSong.song
        let miniature = Miniature(measures: song.measures, score: song.score, fills: song.fills)
        let height = 82.0
        let width = 370.0
        let sizes = [
            (barWidth: 40.0, barsPerLine: 1), (barWidth: 20, barsPerLine: 1), (barWidth: 8, barsPerLine: 4)
        ]
        let wholeHeight = height * Double(sizes.count)
        var picture = VectorPicture(width: width, height: wholeHeight, appearance: appearance)
        for (row, size) in sizes.enumerated() {
            let marks =
                miniature.ground(
                    ofBars: 0..<9,
                    barWidth: size.barWidth,
                    height: height,
                    barsPerLine: size.barsPerLine,
                    isInLoop: false
                ) + miniature.hits(ofBars: 0..<9, barWidth: size.barWidth, height: height)
            picture.draw(marks, at: Point(x: 5, y: Double(row) * height), opacity: 1, visible: nil)
        }
        let name = appearance == .dark ? "Song in miniature" : "Song in miniature light"

        #expect(try !Self.differs(picture.text, from: name))
    }
}
