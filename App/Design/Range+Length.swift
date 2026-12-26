extension Range where Bound == Double {
    /// The distance from the start to the end.
    nonisolated var length: Double { upperBound - lowerBound }

    /// The place between the start and the end.
    nonisolated var middle: Double { (lowerBound + upperBound).half }
}
