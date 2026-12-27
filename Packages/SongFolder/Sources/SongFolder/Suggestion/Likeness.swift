/// Compares two names by their pairs of neighboring letters.
///
/// A typing error, another order of the words or a number in front then changes little.
enum Likeness {
    /// Returns how much of two names is the same, from 0 to 1.
    static func between(_ first: String, and second: String) -> Double {
        let (one, other): ([String: Int], [String: Int]) = (pairs(in: first), pairs(in: second))
        let count: Int = one.values.reduce(0, +) + other.values.reduce(0, +)
        let shared: Int = one.map { pair, number in min(number, other[pair] ?? 0) }.reduce(0, +)
        return count == 0 ? 0 : Double(shared + shared) / Double(count)
    }

    /// Counts the pairs of neighboring letters in each word, where a space stands before the word and after it.
    private static func pairs(in name: String) -> [String: Int] {
        let words: [Substring] = name.lowercased()
            .split { character in !character.isLetter && !character.isNumber }
        let pairs: [String] = words.flatMap { word in
            zip(" \(word)", "\(word) ").map { first, second in "\(first)\(second)" }
        }
        return pairs.reduce(into: [:]) { counts, pair in counts[pair, default: 0] += 1 }
    }
}
