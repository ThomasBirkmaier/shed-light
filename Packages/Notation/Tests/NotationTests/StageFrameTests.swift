import Testing

@testable import Notation

/// Checks what lies over the notes.
@Suite
struct StageFrameTests {
    /// Notes with a width of 100 points beside the names of the drums.
    private static let frame = StageFrame(limits: 50...150, height: 200)

    /// The places of the veils.
    private static func veils(beside loop: Range<Double>) -> [ClosedRange<Double>] {
        frame.veils(beside: loop).compactMap(\.bounds).map { box in box.x...box.x + box.width }
    }

    @Test("[SR-e4208d/AK-w367] lets the bars beside a loop step back")
    func bothSides() {
        #expect(Self.veils(beside: 80..<120) == [50...79, 121...150])
    }

    @Test("[SR-e4208d/AK-w367] leaves the bars of a loop clear where it goes on beyond the stage")
    func longLoop() {
        #expect(Self.veils(beside: 80..<400) == [50...79])
        #expect(Self.veils(beside: -20..<400).isEmpty)
    }

    @Test("[SR-e4208d/AK-whc8] shows the line for marking bars beside the names of the drums")
    func strip() {
        #expect(Self.frame.strip(from: 60).compactMap(\.bounds) == [Box(x: 60, y: 8.5, width: 90, height: 1)])
    }

    @Test("[SR-e4208d/AK-zpms] lets everything step back while the loop is out of view")
    func hiddenLoop() {
        #expect(Self.veils(beside: 200..<400) == [50...150])
        #expect(Self.frame.line(over: 200..<400).isEmpty)
    }

    @Test(
        "[SR-e4208d/AK-u2kw] shows at the edge where the bars are that repeated before",
        arguments: [(70.0..<90, 70.0...90), (10..<40, 60...72), (200..<400, 138...150), (40..<90, 60...90)]
    )
    func restingLine(loop: Range<Double>, line: ClosedRange<Double>) {
        let marks = Self.frame.restingLine(over: loop, from: 60, isLifted: false, isWaiting: false)
        let places = marks.compactMap(\.bounds)
        #expect(places.map { box in box.x...box.x + box.width } == [line])
    }

    @Test("[SR-e4208d/AK-j4sw] shows bars that wait for others at the same place above their line")
    func liftedLine() throws {
        let line = try #require(Self.frame.line(over: 70..<90).first?.bounds)
        let waiting = try #require(
            Self.frame.restingLine(over: 70..<80, from: 60, isLifted: true, isWaiting: true).first?.bounds
        )
        #expect(waiting.y + waiting.height < line.y)
        #expect(waiting.y >= 0)
    }

    @Test("[SR-e4208d/AK-j4sw] marks bars that wait in another way than bars that repeated before")
    func waitingLine() {
        let waiting = Self.frame.restingLine(over: 70..<80, from: 60, isLifted: false, isWaiting: true)
        let resting = Self.frame.restingLine(over: 70..<80, from: 60, isLifted: false, isWaiting: false)

        #expect(waiting == LoopLine.marks(over: 70..<80, y: 9, within: 60...150, state: .waits))
        #expect(resting == LoopLine.marks(over: 70..<80, y: 9, within: 60...150, state: .rests))
    }
}
