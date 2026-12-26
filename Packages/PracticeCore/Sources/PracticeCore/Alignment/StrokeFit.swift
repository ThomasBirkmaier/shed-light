/// Explains the curve of a recording by strokes: each group of strokes gets the strength that fits best.
///
/// This is the method of least squares.
struct StrokeFit {
    /// Added to each group, so two groups with the same strokes do not make the equations unsolvable.
    private static let damping: Double = 2

    /// The moments of the strokes of each group, in rising order without repeats.
    private let groups: [[Int]]

    /// The number of moments of the curve.
    private let frameCount: Int

    /// The lower triangle whose product with its mirror image tells how much the groups overlap.
    private let triangle: [[Double]]

    /// Creates the fit for groups of strokes and a curve with this number of moments.
    init(groups: [[Int]], frameCount: Int) {
        let total: Double = .init(max(frameCount, 1))
        var rows: [[Double]] = []
        for (index, group): (Int, [Int]) in groups.enumerated() {
            var row: [Double] = []
            for (column, other): (Int, [Int]) in groups.prefix(index).enumerated() {
                let expected: Double = Double(group.count) * Double(other.count) / total
                let overlap: Double = Double(Self.sharedCount(group, other)) - expected
                row.append((overlap - Self.product(row, rows[column])) / rows[column][column])
            }
            let size: Double = .init(group.count)
            let rest: Double = size - size * size / total - Self.product(row, row)
            rows.append(row + [max(rest + Self.damping, Self.damping).squareRoot()])
        }
        self.groups = groups
        self.frameCount = frameCount
        triangle = rows
    }

    /// Returns the sum of the products of the numbers at the same places, as far as both lists reach.
    private static func product(_ first: [Double], _ second: [Double]) -> Double {
        zip(first, second).reduce(0) { sum, pair in sum + pair.0 * pair.1 }
    }

    /// Returns the number of moments that both groups have.
    private static func sharedCount(_ first: [Int], _ second: [Int]) -> Int {
        Set(first).intersection(second).count
    }

    /// Returns the share of the curve, from 0 to 1, that the strokes explain if they come later by this shift.
    ///
    /// The curve must have the mean 0 and the variance 1.
    func explainedShare(of curve: [Double], shift: Int) -> Double {
        var solved: [Double] = []
        for (row, group): (Int, [Int]) in groups.enumerated() {
            var sum: Double = 0
            for frame: Int in group where curve.indices.contains(frame + shift) {
                sum += curve[frame + shift]
            }
            solved.append((sum - Self.product(solved, triangle[row])) / triangle[row][row])
        }
        return Self.product(solved, solved) / Double(max(frameCount, 1))
    }
}
