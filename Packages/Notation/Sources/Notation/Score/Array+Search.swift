extension Array where Element == Measure {
    /// The bars from the one to which a hit belongs up to the last one.
    ///
    /// The bars stand in the order of their time, so a search in the middle finds the bar in a long song at once.
    func from(_ position: Double) -> ArraySlice<Measure> {
        let place = Timing.place(of: position)
        let after = partitioningIndex { Timing.place(of: $0.start) > place }
        return self[Swift.max(startIndex, after - 1)...]
    }

    /// Whether a hit falls on a pulse of its bar.
    func hasPulse(at position: Double) -> Bool {
        from(position).first?.hasPulse(at: position) == true
    }
}

extension Array where Element == Note {
    /// The hits between two times, both of them included, in the order of their time.
    func between(_ start: Double, _ end: Double) -> ArraySlice<Note> {
        let first = partitioningIndex { $0.position >= start }
        let last = partitioningIndex { $0.position > end }
        return self[Swift.min(first, last)..<last]
    }
}
