import Notation
import PracticeCore
import SwiftUI

extension Tint {
    /// The color of the bars with a fill.
    static let fillCaption: Self = .init(.highlight)
    /// The color of the bars without a groove.
    static let plainCaption: Self = .init(.grooveGray)

    /// The number of bits of one part of a color.
    private static let partSize: UInt32 = 8
    /// The number of parts of a color without its opacity.
    private static let partCount: Int = 3

    /// Translates a color of the asset catalog.
    init(_ color: Color) {
        let parts: ArraySlice<CGFloat> = (UIColor(color).cgColor.components ?? []).prefix(Self.partCount)
        self.init(
            rgb: parts.reduce(0) { rgb, part in
                let share: CGFloat = min(max(part, 0), 1) * CGFloat(UInt8.max)
                return rgb << Self.partSize | UInt32(share.rounded())
            }
        )
    }
}

extension Groove {
    /// The color of every section with the groove, in the terms of the package that draws the notes.
    var tint: Tint { Tint(color) }
}
