extension RandomAccessCollection {
    /// The index of the first element that meets a condition, or the end if none does.
    ///
    /// The elements that do not meet the condition must all stand before those that do.
    func partitioningIndex(where belongsToSecondPart: (Element) -> Bool) -> Index {
        var low = startIndex
        var remaining = count
        while remaining > 0 {
            let half = remaining.half
            let middle = index(low, offsetBy: half)
            if belongsToSecondPart(self[middle]) {
                remaining = half
            } else {
                low = index(after: middle)
                remaining -= half + 1
            }
        }
        return low
    }
}
