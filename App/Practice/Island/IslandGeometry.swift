import CoreGraphics

/// The places of the controls that live beside the camera island while the iPhone lies on its side.
///
/// Everything glides on a straight way between its place beside the island and its place in the open shape. All places
/// are points from the upper left corner of the display.
nonisolated struct IslandGeometry: Equatable {
    /// The measures of the island and of what stands beside it in points, unless a comment says otherwise.
    private enum Rest {
        /// The distance of the island from the edge of the display, and the one of its middle.
        static let edge: CGFloat = 13
        static let middle: CGFloat = 30.5
        static let width: CGFloat = 35
        static let height: CGFloat = 122
        static let radius: CGFloat = 17.5
        /// How far the middle of the number and of its unit lie above the middle of the island.
        static let numberRise: CGFloat = 132
        static let unitRise: CGFloat = 113.5
        /// How far below the middle of the island the bars start, their length, and the space for each of them.
        static let barDrop: CGFloat = 104
        static let barLength: CGFloat = 30
        static let barWidth: CGFloat = 9
        static let barSpacing: CGFloat = 11
        /// The size of the number compared to the one in the open shape.
        static let numberScale: CGFloat = 0.44
        /// The part of the way after which the unit of the small number is gone.
        static let unitEnd: CGFloat = 0.2
        /// The width that the notes leave free.
        static let margin: CGFloat = 62
        /// The width in which a finger opens the shape.
        static let reach: CGFloat = 66
        /// How far above and below the island a finger still counts as beside it.
        static let space: CGFloat = 14
        /// The least room at the sides of a display with an island.
        static let room: CGFloat = 55
    }

    /// The measures of the open shape.
    private enum Open {
        static let edge: CGFloat = 8
        static let width: CGFloat = 226
        static let radius: CGFloat = 47
        static let top: CGFloat = 20
        static let bottom: CGFloat = 8
        /// The space at the side of the notes, and at the side of the island, which lies above the shape.
        static let innerSide: CGFloat = 24
        static let islandSide: CGFloat = 48
        /// The parts from the top: the number with the original tempo and the bar for the tempo, the levels with their
        /// names, and the button for the click.
        static let tempoHeight: CGFloat = 140
        static let levelSpace: CGFloat = 12
        static let nameHeight: CGFloat = 24
        static let buttonHeight: CGFloat = 44
        /// The distance of the middle of the number from the upper edge of the content.
        static let numberMiddle: CGFloat = 25
        static let margin: CGFloat = 242
        static let reach: CGFloat = 48
        /// The sign at the inner side by which a finger can push the shape back: its distance from the edge of the
        /// shape, and its size.
        static let gripSpace: CGFloat = 8
        static let gripWidth: CGFloat = 4
        static let gripHeight: CGFloat = 44
        /// The part of the way in which the content appears.
        static let contentStart: CGFloat = 0.5
        static let contentTime: CGFloat = 0.42
    }

    /// The parts of a point in which the notes get narrower, so that they do not change for less than a pixel.
    private static let marginSteps: CGFloat = 2

    /// The size of the display.
    let size: CGSize
    /// Tells whether the island lies at the left edge.
    let isLeft: Bool
    /// Tells whether the iPhone has an island; else the shape comes out of the edge.
    let hasIsland: Bool
    /// Tells whether the page with the notes is on its way to the side or gone, away from the island.
    let isAway: Bool
    /// How far the shape is open: from 0 for the island to 1 for the open shape, and a little more on a swing.
    let progress: CGFloat

    /// The black shape.
    var shape: CGRect {
        let openHeight: CGFloat = size.height - Open.edge - Open.edge
        let width: CGFloat = mix(Rest.width, Open.width)
        return rect(
            fromEdge: mix(hasIsland ? Rest.edge : -Rest.width, Open.edge),
            top: mix((size.height - Rest.height).half, Open.edge),
            width: width,
            height: mix(Rest.height, openHeight)
        )
    }

    /// How much of the shape is there, from 0 to 1.
    ///
    /// The closed shape only stands in for the island, which stays in its place while the page moves.
    var shapeOpacity: CGFloat { isAway && progress <= 0 ? 0 : 1 }

    /// The radius of its corners.
    var radius: CGFloat { mix(Rest.radius, Open.radius) }

    /// The place for the content of the open shape.
    var content: CGRect {
        rect(
            fromEdge: Open.edge + Open.islandSide,
            top: Open.edge + Open.top,
            width: Open.width - Open.islandSide - Open.innerSide,
            height: size.height - Open.edge - Open.edge - Open.top - Open.bottom
        )
    }

    /// The part of the content for the tempo.
    var tempo: CGRect {
        CGRect(origin: content.origin, size: CGSize(width: content.width, height: Open.tempoHeight))
    }

    /// The place of the sign by which a finger can push the open shape back.
    var grip: CGRect {
        rect(
            fromEdge: Open.edge + Open.width - Open.gripSpace - Open.gripWidth,
            top: (size.height - Open.gripHeight).half,
            width: Open.gripWidth,
            height: Open.gripHeight
        )
    }

    /// How much of the content of the open shape is there, from 0 to 1.
    var contentOpacity: CGFloat {
        min(max((progress - Open.contentStart) / Open.contentTime, 0), 1)
    }

    /// The size of the number compared to the one in the open shape.
    var numberScale: CGFloat { mix(Rest.numberScale, 1) }

    /// The middle of the unit below the small number.
    var unit: CGPoint {
        CGPoint(x: islandMiddle, y: size.height.half - Rest.unitRise)
    }

    /// How much of the unit below the small number is there, from 0 to 1.
    var unitOpacity: CGFloat { min(max(1 - progress / Rest.unitEnd, 0), 1) }

    /// The width that the notes leave free at the side of the island.
    var margin: CGFloat {
        (mix(Rest.margin, Open.margin) * Self.marginSteps).rounded() / Self.marginSteps
    }

    /// The length of an upright bar in the open shape.
    private var barLength: CGFloat { level(0, of: 1).height - Open.nameHeight }

    /// The distance of the middle of the island from the left edge of the display.
    private var islandMiddle: CGFloat { isLeft ? Rest.middle : size.width - Rest.middle }

    /// Tells whether a display has an island.
    ///
    /// - Parameter room: The room that the system leaves at each side of an iPhone on its side.
    /// - Returns: Whether that is enough for an island.
    static func hasIsland(in room: CGFloat) -> Bool { room > Rest.room }

    /// Tells whether a place lies beside the island, and not above or below it.
    ///
    /// - Parameters:
    ///   - place: The distance of the place from the upper edge of the display.
    ///   - height: The height of the display.
    /// - Returns: Whether it lies there.
    static func isBesideIsland(_ place: CGFloat, height: CGFloat) -> Bool {
        abs(place - height.half) <= Rest.height.half + Rest.space
    }

    /// Returns the part of the display in which a finger opens or closes the shape.
    ///
    /// - Parameter isOpen: Whether the shape is open or on its way there; then its controls need the room.
    /// - Returns: The strip beside the island.
    func reach(isOpen: Bool) -> CGRect {
        rect(fromEdge: 0, top: 0, width: isOpen ? Open.reach : Rest.reach, height: size.height)
    }

    /// Returns the upper left corner of the number.
    ///
    /// - Parameter number: The size of the number in the open shape.
    /// - Returns: The corner.
    func number(ofSize number: CGSize) -> CGPoint {
        let middle: CGFloat = mix(size.height.half - Rest.numberRise, content.minY + Open.numberMiddle)
        return CGPoint(
            x: mix(islandMiddle - (number.width * Rest.numberScale).half, content.minX),
            y: middle - (number.height * numberScale).half
        )
    }

    /// Returns the place of an upright bar for a level.
    ///
    /// - Parameters:
    ///   - index: The index of the level from the left.
    ///   - count: The number of levels.
    /// - Returns: The place, which is wider than the bar in it.
    func bar(_ index: Int, of count: Int) -> CGRect {
        let all: CGFloat = CGFloat(count - 1) * Rest.barSpacing + Rest.barWidth
        let column: CGRect = level(index, of: count)
        return CGRect(
            x: mix(islandMiddle - all.half + CGFloat(index) * Rest.barSpacing, column.minX),
            y: mix(size.height.half + Rest.barDrop, column.minY),
            width: mix(Rest.barWidth, column.width),
            height: mix(Rest.barLength, barLength)
        )
    }

    /// Returns the part of the content for a level with its name.
    ///
    /// - Parameters:
    ///   - index: The index of the level from the left.
    ///   - count: The number of levels.
    /// - Returns: The place.
    func level(_ index: Int, of count: Int) -> CGRect {
        let width: CGFloat = content.width / CGFloat(count)
        let top: CGFloat = tempo.maxY + Open.levelSpace
        return CGRect(
            x: content.minX + CGFloat(index) * width,
            y: top,
            width: width,
            height: content.maxY - Open.buttonHeight - top
        )
    }

    /// Returns the place for the button to the settings of the click: below the last level, which is that of the click.
    ///
    /// - Parameter count: The number of levels.
    /// - Returns: The place.
    func button(below count: Int) -> CGRect {
        let last: CGRect = level(count - 1, of: count)
        return CGRect(x: last.minX, y: last.maxY, width: last.width, height: Open.buttonHeight)
    }

    /// Returns a value on the way from the island to the open shape.
    private func mix(_ rest: CGFloat, _ open: CGFloat) -> CGFloat {
        rest + (open - rest) * progress
    }

    /// Returns a rectangle at some distance from the edge of the display at which the island lies.
    private func rect(fromEdge edge: CGFloat, top: CGFloat, width: CGFloat, height: CGFloat) -> CGRect {
        CGRect(x: isLeft ? edge : size.width - edge - width, y: top, width: width, height: height)
    }
}
