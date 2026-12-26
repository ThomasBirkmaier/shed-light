extension Double {
    /// One half of the number.
    var half: Double { self / 2 } // swiftlint:disable:this no_magic_numbers - The name says it.

    /// The number itself, or the nearest limit if it lies outside of the limits.
    func clamped(to limits: ClosedRange<Double>) -> Double {
        Swift.max(limits.lowerBound, Swift.min(self, limits.upperBound))
    }

    /// Whether two times are so close that a drummer means the same moment.
    func isTogether(with other: Double) -> Bool {
        let looseness = 0.06
        return abs(self - other) < looseness
    }
}
