extension Array {
    /// Returns the index of the last element whose value is not above the given one, or 0 if there is none.
    ///
    /// The values must rise along the array.
    func lastIndex<Value: Comparable>(atOrBefore value: Value, by key: (Element) -> Value) -> Int {
        let later: Int = firstIndex(after: value, by: key)
        return later == 0 ? 0 : later - 1
    }

    /// Returns the index of the first element whose value is above the given one, or the end of the array.
    ///
    /// The values must rise along the array.
    func firstIndex<Value: Comparable>(after value: Value, by key: (Element) -> Value) -> Int {
        partitionPoint { element in key(element) > value }
    }

    /// Returns the index of the first element whose value is not below the given one, or the end of the array.
    ///
    /// The values must rise along the array.
    func firstIndex<Value: Comparable>(atOrAfter value: Value, by key: (Element) -> Value) -> Int {
        partitionPoint { element in key(element) >= value }
    }

    /// Returns the elements in the order of their values; equal values keep their order.
    func stablySorted<Value: Comparable>(by key: (Element) -> Value) -> [Element] {
        enumerated()
            .sorted { first, second in
                let (left, right): (Value, Value) = (key(first.element), key(second.element))
                return left == right ? first.offset < second.offset : left < right
            }
            .map(\.element)
    }

    /// Returns the index of the first element that belongs to the later part of the array, or its end.
    private func partitionPoint(isLater: (Element) -> Bool) -> Int {
        var bounds: Range<Int> = indices
        while !bounds.isEmpty {
            let middle: Int = bounds.lowerBound + bounds.count.half
            bounds = isLater(self[middle]) ? bounds.lowerBound..<middle : (middle + 1)..<bounds.upperBound
        }
        return bounds.lowerBound
    }
}
