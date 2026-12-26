import CoreFoundation

/// The places of all fingers on a picture.
struct Fingers {
    /// A finger at its place.
    private struct Finger {
        /// Tells the finger from the others.
        let id: Int
        /// The place of the finger.
        var point: CGPoint
    }

    /// The fingers in the order in which they went down.
    private var fingers: [Finger] = []

    /// The number of fingers.
    var count: Int { fingers.count }

    /// Two fingers, or nothing if there are more or less.
    var pinch: Pinch? {
        guard let first: Finger = fingers.first, let last: Finger = fingers.last, count == 1 + 1 else {
            return nil
        }
        return Pinch(first.point, last.point)
    }

    /// Adds a finger that goes down.
    mutating func add(_ id: Int, at point: CGPoint) {
        fingers.append(Finger(id: id, point: point))
    }

    /// Moves a finger.
    ///
    /// - Returns: False if the finger is unknown, because something else took it.
    mutating func move(_ id: Int, to point: CGPoint) -> Bool {
        guard let index: Int = fingers.firstIndex(where: { finger in finger.id == id }) else {
            return false
        }
        fingers[index].point = point
        return true
    }

    /// Removes a finger that leaves the picture.
    ///
    /// - Returns: True if it was the last one.
    mutating func remove(_ id: Int) -> Bool {
        let old: Int = count
        fingers.removeAll { finger in finger.id == id }
        return old > 0 && fingers.isEmpty
    }

    /// Forgets all fingers.
    mutating func removeAll() {
        fingers = []
    }
}
