/// The energy of the same moments of two recordings, and how much of it they share.
struct SharedSound {
    /// Two recordings without a sound.
    static let silence: Self = .init(first: 0, second: 0, shared: 0)

    /// The energy of the first recording.
    let first: Double
    /// The energy of the second recording.
    let second: Double
    /// The energy that both have in common.
    let shared: Double

    /// How loud both are together, which is high only if none of them is quiet.
    var loudness: Double { (first * second).squareRoot() }

    /// The share that both have in common, from -1 to 1.
    var correlation: Double { shared / loudness }

    /// Takes the energies.
    private init(first: Double, second: Double, shared: Double) {
        self.first = first
        self.second = second
        self.shared = shared
    }

    /// Compares two pieces with the same number of samples.
    init(_ first: ArraySlice<Float>, _ second: ArraySlice<Float>) {
        var energy: Double = 0
        var otherEnergy: Double = 0
        var sharedEnergy: Double = 0
        for (one, other): (Float, Float) in zip(first, second) {
            energy += Double(one * one)
            otherEnergy += Double(other * other)
            sharedEnergy += Double(one * other)
        }
        self.init(first: energy, second: otherEnergy, shared: sharedEnergy)
    }

    /// Compares how two pieces with the same number of samples change from each sample to the next.
    ///
    /// This removes most of the bass, which can be alike in recordings that have nothing in common.
    init(changesOf first: ArraySlice<Float>, and second: ArraySlice<Float>) {
        let changes: ([Float], [Float]) = (Self.changes(of: first), Self.changes(of: second))
        self.init(changes.0[...], changes.1[...])
    }

    /// Returns the differences between each sample and the next one.
    static func changes(of samples: ArraySlice<Float>) -> [Float] {
        zip(samples.dropFirst(), samples).map(-)
    }

    /// Joins two pairs of pieces.
    static func + (one: Self, other: Self) -> Self {
        Self(
            first: one.first + other.first,
            second: one.second + other.second,
            shared: one.shared + other.shared
        )
    }
}
