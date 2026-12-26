import CoreFoundation

/// The measures of a large number with its unit, in points.
struct ReadingStyle {
    /// The measures on an upright iPhone.
    private enum Upright {
        static let size: CGFloat = 68
        static let unitSize: CGFloat = 30
        static let tracking: CGFloat = -3.2
        static let spacing: CGFloat = 5
    }

    /// The measures in the open shape at the camera island.
    private enum Island {
        static let size: CGFloat = 50
        static let unitSize: CGFloat = 19
        static let tracking: CGFloat = -2.3
        static let spacing: CGFloat = 4
    }

    /// The style on an upright iPhone.
    static let upright: Self = .init(
        size: Upright.size,
        unitSize: Upright.unitSize,
        tracking: Upright.tracking,
        spacing: Upright.spacing
    )
    /// The style in the open shape at the camera island.
    static let island: Self = .init(
        size: Island.size,
        unitSize: Island.unitSize,
        tracking: Island.tracking,
        spacing: Island.spacing
    )

    /// The size of the digits.
    let size: CGFloat
    /// The size of the unit.
    let unitSize: CGFloat
    /// How much closer the digits stand than usual.
    let tracking: CGFloat
    /// The space between the number and the unit.
    let spacing: CGFloat
}
