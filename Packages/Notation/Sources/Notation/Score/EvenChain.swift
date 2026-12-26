/// Times that follow each other in equal steps.
struct EvenChain: Equatable {
    /// The times in ascending order, at least two.
    let positions: [Double]
    /// The step between the first two times.
    let step: Double
}

extension [Double] {
    /// Splits ascending times into the chains of at least two times whose steps are equal.
    ///
    /// - Parameter tolerance: The largest difference at which two steps count as equal.
    /// - Returns: The chains; the last time of one chain is the first of the next.
    func evenChains(within tolerance: Double) -> [EvenChain] {
        var chains: [EvenChain] = []
        var start = startIndex
        while start + 1 < endIndex {
            let step = self[start + 1] - self[start]
            var end = start + 1
            while end + 1 < endIndex, abs(self[end + 1] - self[end] - step) < tolerance {
                end += 1
            }
            chains.append(EvenChain(positions: Array(self[start...end]), step: step))
            start = end
        }
        return chains
    }
}
