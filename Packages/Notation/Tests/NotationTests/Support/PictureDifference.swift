import RegexBuilder

/// The first place at which two SVG files differ so much that an eye could see it.
struct PictureDifference: Equatable, CustomStringConvertible {
    /// The largest difference in points that comes from rounding a number.
    private static let tolerance: Double = 0.03

    /// The number of the first line that differs, starting at 1.
    let lineNumber: Int
    /// The line of the present picture, empty if the picture ends before it.
    let present: String
    /// The line of the approved picture, empty if the picture ends before it.
    let approved: String

    /// The place and both lines.
    var description: String {
        "line \(lineNumber):\n  present:  \(present)\n  approved: \(approved)"
    }

    /// Finds the first difference, or nothing if the pictures look the same.
    init?(between present: String, and approved: String) {
        let presentLines = present.split(separator: "\n", omittingEmptySubsequences: false)
        let approvedLines = approved.split(separator: "\n", omittingEmptySubsequences: false)
        for index in 0..<max(presentLines.count, approvedLines.count) {
            let first = presentLines.indices.contains(index) ? String(presentLines[index]) : ""
            let second = approvedLines.indices.contains(index) ? String(approvedLines[index]) : ""
            if !Self.looksSame(first, second) {
                lineNumber = index + 1
                self.present = first
                self.approved = second
                return
            }
        }
        return nil
    }

    /// Whether two lines have the same text and almost the same numbers.
    private static func looksSame(_ first: String, _ second: String) -> Bool {
        guard first != second else {
            return true
        }
        let number = Regex {
            Optionally("-")
            OneOrMore(.digit)
            Optionally {
                "."
                OneOrMore(.digit)
            }
        }
        let numbers = [first, second].map { line in
            line.matches(of: number).compactMap { Double($0.output) }
        }
        guard first.replacing(number, with: "#") == second.replacing(number, with: "#") else {
            return false
        }
        return zip(numbers[0], numbers[1]).allSatisfy { abs($0 - $1) <= tolerance }
    }
}
