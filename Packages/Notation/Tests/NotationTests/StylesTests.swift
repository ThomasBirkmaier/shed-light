import Testing

@testable import Notation

/// Checks what sets the styles apart that draw no blocks.
@Suite
struct StylesTests {
    /// A stage on which the rows have their usual size.
    private static let stage = Stage(width: 412, height: 520)
    /// The width of a sixteenth note in points.
    private static let scale: Double = 22

    /// The picture of a bar in a style.
    private static func picture(of tab: Tab, in style: NotationStyle) throws -> any RowPicture {
        let song = TabSong([tab])
        let layout = song.layout(visibility: .all, stage: stage, style: style, scale: scale)
        return style.picture(of: try #require(layout.rows.first))
    }

    /// The boxes of all marks with a color.
    private static func boxes(of tint: Tint, in picture: any RowPicture) -> [Box] {
        picture.hits().filter { $0.tint == tint }.compactMap(\.bounds)
    }

    /// The thin lines that show where the hands go.
    private static func lines(in marks: [Mark]) -> [Mark] {
        marks.filter { mark in
            guard case .stroke(.line, let tint, _) = mark else {
                return false
            }
            return tint.opacity < 1
        }
    }

    @Test("[SR-249909/AK-pyx7] keeps the snare and the kick at their heights in every style")
    func heights() throws {
        let bar = Tab.groove([.snare: "X---", .kick: "X---"])
        let middles = try NotationStyle.allCases.map { style in
            try Self.picture(of: bar, in: style).names().compactMap { mark -> Double? in
                if case .label(let label) = mark, ["Kick", "Snare"].contains(label.text) {
                    return label.origin.y
                }
                return nil
            }
        }

        #expect(middles.first?.count == 2)
        #expect(Set(middles).count == 1)
    }

    @Test("[SR-f71d30/AK-v3wp] joins the hits of a way from the snare to the high tom")
    func path() throws {
        let picture = try Self.picture(
            of: .fill([.snare: "XXXX------------", .highTom: "----XXXX--------"]),
            in: .handPath
        )

        #expect(Self.boxes(of: Palette.handPath, in: picture).count == 7)
    }

    @Test(
        "[SR-f71d30/AK-k4rx] keeps the way of the hands while the foot closes the hi-hat",
        arguments: [true, false])
    func pedal(hasPedal: Bool) throws {
        let foot = hasPedal ? "X---X---X---X---" : ""
        let tab = Tab.fill([.snare: "XX--XX----------", .highTom: "--XX--XX--------", .hiHatPedal: foot])
        let song = TabSong([tab])

        let path = Self.boxes(of: Palette.handPath, in: try Self.picture(of: tab, in: .handPath))
        let blocks = try Self.picture(of: tab, in: .blocks).hits()
        let small = Miniature(measures: song.measures, score: song.score, fills: song.fills)
            .hits(ofBars: 0..<1, step: 2.5, height: 80)

        #expect(path.count == 7)
        #expect(Self.lines(in: blocks).count == 3)
        #expect(Self.lines(in: small).count == 3)
    }

    @Test("[SR-f71d30/AK-n7rb] lets the hands rest")
    func rest() throws {
        let picture = try Self.picture(
            of: .fill([.snare: "X---------------", .highTom: "----X-----------"]),
            in: .handPath
        )

        #expect(Self.boxes(of: Palette.handPath, in: picture).isEmpty)
    }

    @Test("[SR-f71d30/AK-p02v] stops the line at a cymbal")
    func cymbal() throws {
        let picture = try Self.picture(
            of: .fill([.snare: "X-X-------------", .leftCrash: "-X--------------"]),
            in: .handPath
        )

        #expect(Self.boxes(of: Palette.handPath, in: picture).isEmpty)
    }

    @Test("[SR-ae8870/AK-kddx] draws one beam over the hits of a beat")
    func beam() throws {
        let picture = try Self.picture(of: .fill([.snare: "XXXX------------"]), in: .score)
        let heads = picture.hitBoxes(on: .snare)
        let first = try #require(heads.first)
        let last = try #require(heads.last)
        let lines = picture.hits().filter { $0.tint.opacity < 1 }.compactMap(\.bounds)
        let wide = lines.filter { $0.width > $0.height }
        let beam = try #require(wide.first)

        #expect(wide.count == 1)
        #expect(beam.x < first.x + first.width)
        #expect(beam.x + beam.width > last.x)
        #expect(beam.y + beam.height < first.y)
    }

    @Test("[SR-ae8870/AK-g4dq] keeps a beam below the numbers of the beats")
    func highBeam() throws {
        let song = TabSong([.groove([.leftCrash: "X-X-------------", .kick: "X-X-------------"])])
        let lowStage = Stage(width: Self.stage.width, height: 90)
        let layout = song.layout(visibility: .all, stage: lowStage, style: .score, scale: Self.scale)
        let picture = NotationStyle.score.picture(of: try #require(layout.rows.first))
        let lines = picture.hits().filter { $0.tint.opacity < 1 }.compactMap(\.bounds)
        let top = try #require(lines.map(\.y).min())

        #expect(top >= RowGeometry.headHeight)
    }

    @Test("[SR-ae8870/AK-zkb7] draws no beam over two beats")
    func beats() throws {
        let picture = try Self.picture(of: .fill([.snare: "X---X-----------"]), in: .score)

        #expect(picture.hits().allSatisfy { $0.tint.opacity == 1 })
    }

    @Test("[SR-ae8870/AK-xk8p] joins a crash and the kick with a stem")
    func stem() throws {
        let hit = "X---------------"
        let picture = try Self.picture(of: .groove([.leftCrash: hit, .kick: hit]), in: .score)
        let stem = try #require(picture.hits().first { $0.tint.opacity < 1 }?.bounds)
        let crash = try #require(picture.hitBoxes(on: .crash).first)
        let kick = try #require(picture.hitBoxes(on: .kick).first)

        #expect(stem.y > crash.y)
        #expect(abs(stem.y + stem.height - kick.y) < 1)
    }

    @Test("[SR-02c081/AK-z3nr] fills the rest of the beat after a hit")
    func restOfBeat() throws {
        let picture = try Self.picture(of: .groove([.snare: "----X-----------"]), in: .grid)
        let pale = picture.hits().filter { $0.tint.opacity < 1 }.compactMap(\.bounds)
        let end = picture.x(of: 8)
        let block = try #require(pale.first)

        #expect(pale.count == 1)
        #expect(block.x == picture.x(of: 4))
        #expect((end - 10..<end).contains(block.x + block.width))
    }

    @Test("[SR-02c081/AK-q8qx] leaves nothing pale between sixteenth notes")
    func fastHits() throws {
        let picture = try Self.picture(of: .fill([.snare: "XXXXXXXXXXXXXXXX"]), in: .grid)

        #expect(picture.hits().count == 16)
        #expect(picture.hits().allSatisfy { $0.tint.opacity == 1 })
    }
}
