extension Int {
    /// Half of a number that is not negative, rounded down.
    var half: Int { self >> 1 }

    /// Returns the whole number that is nearest to this number divided by the given one; both are not negative.
    func nearestQuotient(dividedBy divisor: Int) -> Int { (self + divisor.half) / divisor }

    /// Returns the number within the range that is nearest to this one.
    func clamped(to range: ClosedRange<Int>) -> Int {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}
