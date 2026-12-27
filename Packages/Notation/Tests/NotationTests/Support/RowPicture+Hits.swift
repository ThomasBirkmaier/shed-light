@testable import Notation

extension RowPicture {
    /// The boxes of all marks that stand for one hit each, from the left to the right.
    var hitBoxes: [Box] {
        hits()
            .filter { $0.tint.opacity == 1 && $0.tint != Palette.stage }
            .compactMap(\.bounds)
            .sorted { $0.x < $1.x }
    }

    /// The boxes of the marks that stand for hits on one line, from the left to the right.
    func hitBoxes(on lane: Lane) -> [Box] {
        hits().filter { $0.tint == lane.tint }.compactMap(\.bounds).sorted { $0.x < $1.x }
    }

    /// Whether the space between two marks is filled, so that an eye sees one block.
    func areJoined(_ first: Box, _ second: Box) -> Bool {
        hits().compactMap(\.bounds).contains { box in
            box.x <= first.x + first.width && box.x + box.width >= second.x
                && box.y < first.y + first.height && box.y + box.height > first.y
        }
    }
}
