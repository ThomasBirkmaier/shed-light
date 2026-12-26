import Testing

@testable import Notation

/// Checks the line above the bars that repeat.
@Suite
struct LoopLineTests {
    /// The shape of the line in a picture of 100 points.
    private static func line(over range: Range<Double>) -> [Mark] {
        LoopLine.marks(over: range, y: 9, within: 0...100, state: .repeats)
    }

    /// A line with a radius for each end.
    private static func box(x: Double, width: Double, radius: Double) -> [Mark] {
        [.fill(.box(Box(x: x, y: 7.5, width: width, height: 3), radius: radius), Palette.now)]
    }

    @Test("[SR-e4208d/AK-sd06] rounds both ends of the line if they are in view")
    func wholeLine() {
        #expect(Self.line(over: 20..<60) == Self.box(x: 20, width: 40, radius: 1.5))
    }

    @Test("[SR-e4208d/AK-s05c] cuts the line off where its bars go on beyond the picture")
    func longLine() {
        #expect(Self.line(over: -40..<160) == Self.box(x: 0, width: 100, radius: 0))
    }

    @Test("[SR-e4208d/AK-zpms] draws nothing if none of the bars is in view")
    func hiddenLine() {
        #expect(Self.line(over: 120..<160).isEmpty)
    }

    @Test("[SR-e4208d/AK-r7pd] makes the line pale while its bars do not repeat")
    func restingLine() {
        let marks = LoopLine.marks(over: 20..<60, y: 9, within: 0...100, state: .rests)
        let shape = Outline.box(Box(x: 20, y: 7.5, width: 40, height: 3), radius: 1.5)
        #expect(marks == [.fill(shape, Palette.now.opacity(0.3))])
    }

    @Test("[SR-e4208d/AK-j4sw] makes the line of bars that wait stand out more than that of bars that rest")
    func waitingLine() {
        let marks = LoopLine.marks(over: 20..<60, y: 9, within: 0...100, state: .waits)
        let shape = Outline.box(Box(x: 20, y: 7.5, width: 40, height: 3), radius: 1.5)
        #expect(marks == [.fill(shape, Palette.now.opacity(0.6))])
    }
}
