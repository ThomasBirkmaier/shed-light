/// Explains the curve of a recording by strokes: each group of strokes gets the strength that fits best.
///
/// This is the method of least squares.
struct StrokeFit {
    /// Added to each group, so two groups with the same strokes do not make the equations unsolvable.
    private static let damping: Double = 2

    /// The places of the strokes of each group on the curve, without repeats; they can lie between two moments.
    private let groups: [[Double]]

    /// The curve of the recording, with the mean 0 and the variance 1.
    private let curve: [Double]

    /// The lower triangle whose product with its mirror image tells how much the groups overlap.
    private let triangle: [[Double]]

    /// Creates the fit for groups of strokes and a curve with the mean 0 and the variance 1.
    init(groups: [[Double]], curve: [Double]) {
        let total: Double = .init(max(curve.count, 1))
        let moments: [Set<Int>] = groups.map { group in Set(group.map { place in Int(place) }) }
        var rows: [[Double]] = []
        for (index, group): (Int, Set<Int>) in moments.enumerated() {
            var row: [Double] = []
            for (column, other): (Int, Set<Int>) in moments.prefix(index).enumerated() {
                let expected: Double = Double(group.count) * Double(other.count) / total
                let overlap: Double = Double(group.intersection(other).count) - expected
                row.append((overlap - Self.product(row, rows[column])) / rows[column][column])
            }
            let size: Double = .init(group.count)
            let rest: Double = size - size * size / total - Self.product(row, row)
            rows.append(row + [max(rest + Self.damping, Self.damping).squareRoot()])
        }
        self.groups = groups
        self.curve = curve
        triangle = rows
    }

    /// Returns the sum of the products of the numbers at the same places, as far as both lists reach.
    private static func product(_ first: [Double], _ second: [Double]) -> Double {
        zip(first, second).reduce(0) { sum, pair in sum + pair.0 * pair.1 }
    }

    /// Returns the share of the curve, from 0 to 1, that the strokes explain if they come later by this shift.
    ///
    /// A stroke beyond the recording counts like the others of its group, because nobody can tell how it sounds.
    func explainedShare(at shift: Double) -> Double {
        var solved: [Double] = []
        for (row, group): (Int, [Double]) in groups.enumerated() {
            var sum: Double = 0
            var count: Int = 0
            for place: Double in group {
                if let height: Double = height(at: place + shift) {
                    sum += height
                    count += 1
                }
            }
            let full: Double = sum * Double(group.count) / Double(max(count, 1))
            solved.append((full - Self.product(solved, triangle[row])) / triangle[row][row])
        }
        return Self.product(solved, solved) / Double(max(curve.count, 1))
    }

    /// Returns the share of the strokes at whose places a sound starts if they come later by this shift.
    func heardShare(at shift: Double) -> Double {
        let places: [Double] = groups.flatMap(\.self)
        let heard: Int = places.count { place in (height(at: place + shift) ?? 0) > 0 }
        return Double(heard) / Double(max(places.count, 1))
    }

    /// Returns the height of the curve at a place, or nothing beyond its ends.
    private func height(at place: Double) -> Double? {
        let moment: Double = place.rounded(.down)
        let index: Int = .init(moment)
        guard index >= 0, index + 1 < curve.count else {
            return nil
        }
        return curve[index] + (curve[index + 1] - curve[index]) * (place - moment)
    }
}
