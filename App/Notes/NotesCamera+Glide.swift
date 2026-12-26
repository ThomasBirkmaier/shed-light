import Foundation

extension NotesCamera {
    /// A way from one part of the song to another.
    struct Glide {
        /// How long the stage needs for the way, in seconds.
        static let duration: TimeInterval = 0.32

        /// The part from which the way starts.
        let start: Range<Double>
        /// The time since then in seconds.
        var elapsed: TimeInterval = 0

        /// Tells whether the stage has arrived.
        var isOver: Bool { elapsed >= Self.duration }

        /// Returns the part of the song that the stage shows on its way to another one.
        func window(to target: Range<Double>) -> Range<Double> {
            guard !isOver else {
                return target
            }
            let left: Double = 1 - elapsed / Self.duration
            // The way ends slowly.
            let rest: Double = left * left * left
            let first: Double = target.lowerBound + (start.lowerBound - target.lowerBound) * rest
            let last: Double = target.upperBound + (start.upperBound - target.upperBound) * rest
            return first..<last
        }
    }
}
