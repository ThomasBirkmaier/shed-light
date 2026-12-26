/// Explains the curve of a recording by strokes: each group of strokes gets the strength that fits best.
///
/// This is the method of least squares. Only the part of the recording from the first to the last stroke counts, so
/// strokes that are only a part of the song do not fit a loud part of the recording better than their own one.
struct StrokeFit {
    /// The part of the recording that the strokes lie in if they come later by a shift.
    private struct Window {
        /// The number of its moments.
        let length: Double

        /// The mean height of the curve.
        let mean: Double

        /// The sum of the squares of the distances from the mean.
        let energy: Double
    }

    /// The heights of the curve at the strokes of a group, for each of several shifts.
    private struct Heights {
        /// The sum of the heights at the strokes that lie within the recording.
        var sums: [Double]

        /// The number of these strokes.
        var counts: [Int]
    }

    /// Added to each group, so two groups with the same strokes do not make the equations unsolvable.
    private static let damping: Double = 2

    /// The number of strokes of a group that must lie within the recording, so chance does not decide.
    private static let minimumGroupSize: Int = 4

    /// The places of the strokes of each group on the curve, without repeats; they can lie between two moments.
    private let groups: [[Double]]

    /// The curve of the recording.
    private let curve: [Double]

    /// The lower triangle whose product with its mirror image tells how much the groups overlap.
    private let triangle: [[Double]]

    /// The number of moments before the first stroke and after the last one that count, too.
    private let margin: Double

    /// The place at which the strokes begin, with the margin before it.
    private let start: Double

    /// The number of moments that the strokes take, with the margin on both sides.
    private let length: Double

    /// For each moment the sum of the heights before it, and at the end the whole sum.
    private let sums: [Double]

    /// For each moment the sum of the squares of the heights before it, and at the end the whole sum.
    private let squares: [Double]

    /// Creates the fit for groups of strokes and a curve, with a margin around the strokes in moments.
    init(groups: [[Double]], curve: [Double], margin: Double) {
        let places: [Double] = groups.flatMap(\.self)
        self.groups = groups
        self.curve = curve
        self.margin = margin
        start = (places.min() ?? 0) - margin
        length = (places.max() ?? 0) + margin - start
        triangle = Self.triangle(of: groups, length: length)
        sums = Self.runningSums(of: curve)
        squares = Self.runningSums(of: curve.map { height in height * height })
    }

    /// Returns the lower triangle that solves the equations for groups of strokes in a part with this length.
    private static func triangle(of groups: [[Double]], length: Double) -> [[Double]] {
        let moments: [Set<Int>] = groups.map { group in Set(group.map { place in Int(place) }) }
        var rows: [[Double]] = []
        for (index, group): (Int, Set<Int>) in moments.enumerated() {
            var row: [Double] = []
            for (column, other): (Int, Set<Int>) in moments.prefix(index).enumerated() {
                let expected: Double = Double(group.count) * Double(other.count) / length
                let overlap: Double = Double(group.intersection(other).count) - expected
                row.append((overlap - product(row, rows[column])) / rows[column][column])
            }
            let size: Double = .init(group.count)
            let rest: Double = size - size * size / length - product(row, row)
            rows.append(row + [max(rest + damping, damping).squareRoot()])
        }
        return rows
    }

    /// Returns the sum of the products of the numbers at the same places, as far as both lists reach.
    private static func product(_ first: [Double], _ second: [Double]) -> Double {
        zip(first, second).reduce(0) { sum, pair in sum + pair.0 * pair.1 }
    }

    /// Returns 0 and then the sum of the numbers up to each one.
    private static func runningSums(of numbers: [Double]) -> [Double] {
        var sum: Double = 0
        return [0]
            + numbers.map { number in
                sum += number
                return sum
            }
    }

    /// Returns the share of the curve, from 0 to 1, that the strokes explain if they come later by a shift.
    ///
    /// The first number belongs to the given shift, each further one to a shift that is larger by one moment. If only
    /// a part of the strokes lies within the recording, the share gets smaller by the missing part.
    func explainedShares(from shift: Double, count: Int) -> [Double] {
        let windows: [Window] = (0..<count).map { index in window(at: shift + Double(index)) }
        var solved: [[Double]] = []
        for (group, row): ([Double], [Double]) in zip(groups, triangle) {
            let heights: Heights = heights(of: group, from: shift, count: count)
            solved.append(
                windows.indices.map { index in
                    let inside: Double = .init(heights.counts[index])
                    guard heights.counts[index] >= Self.minimumGroupSize else {
                        return 0
                    }
                    let excess: Double = heights.sums[index] - inside * windows[index].mean
                    let full: Double = excess * (Double(group.count) / inside).squareRoot()
                    let known: Double = zip(solved, row).reduce(0) { sum, pair in
                        sum + pair.0[index] * pair.1
                    }
                    return (full - known) / (row.last ?? 1)
                }
            )
        }
        return windows.enumerated().map { index, window in
            guard window.energy > 0, window.length > margin + margin else {
                return 0
            }
            let explained: Double = solved.reduce(0) { sum, group in sum + group[index] * group[index] }
            return min(explained / window.energy, 1) * window.length / length
        }
    }

    /// Returns the share of the strokes at whose places a sound starts if they come later by this shift.
    ///
    /// Strokes beyond the recording do not count.
    func heardShare(at shift: Double) -> Double {
        let strokes: [Heights] = groups.flatMap(\.self).map { place in
            heights(of: [place], from: shift, count: 1)
        }
        let inside: Int = strokes.count { stroke in stroke.counts != [0] }
        let heard: Int = strokes.count { stroke in stroke.sums.contains { height in height > 0 } }
        return Double(heard) / Double(max(inside, 1))
    }

    /// Returns the part of the recording that the strokes lie in if they come later by this shift.
    private func window(at shift: Double) -> Window {
        let first = Int(start + shift).clamped(to: 0...curve.count)
        let last = Int(start + length + shift).clamped(to: first...curve.count)
        let count: Double = .init(last - first)
        let mean: Double = (sums[last] - sums[first]) / max(count, 1)
        return Window(length: count, mean: mean, energy: squares[last] - squares[first] - mean * mean * count)
    }

    /// Returns the heights at the strokes of a group for this shift and for each that is larger by one more moment.
    private func heights(of group: [Double], from shift: Double, count: Int) -> Heights {
        var totals: [Double] = .init(repeating: 0, count: count)
        // The changes of the number of strokes within the recording from one shift to the next.
        var changes: [Int] = .init(repeating: 0, count: count + 1)
        for place: Double in group {
            let moment: Double = (place + shift).rounded(.down)
            let part: Double = place + shift - moment
            let index: Int = .init(moment)
            let first: Int = max(-index, 0)
            let end: Int = min(curve.count - 1 - index, count)
            guard first < end else {
                continue
            }
            changes[first] += 1
            changes[end] -= 1
            for step: Int in first..<end {
                totals[step] += curve[index + step] * (1 - part) + curve[index + step + 1] * part
            }
        }
        var inside: Int = 0
        let counts: [Int] = changes.dropLast().map { change in
            inside += change
            return inside
        }
        return Heights(sums: totals, counts: counts)
    }
}
