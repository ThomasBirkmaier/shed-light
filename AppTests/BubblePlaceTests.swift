import CoreGraphics
import Testing

@testable import ShedLight

/// Checks where the value beside a finger stands.
@Suite("Place of the bubble")
struct BubblePlaceTests {
    /// The size of the bubble in points.
    private static let size: CGFloat = 116

    @Test("[SR-efe3d4/AK-c9wk] keeps away from the finger and stays on the screen", arguments: [false, true])
    func staysClear(isWide: Bool) {
        let screen: CGSize = isWide ? CGSize(width: 956, height: 440) : CGSize(width: 440, height: 956)
        let place: BubblePlace = .init(size: Self.size, screen: screen, isWide: isWide)
        let inside: CGRect = .init(origin: .zero, size: screen)
        for x: CGFloat in stride(from: 10, to: screen.width, by: 20) {
            for y: CGFloat in stride(from: 10, to: screen.height, by: 20) {
                let finger: CGPoint = .init(x: x, y: y)
                let center: CGPoint = place.center(beside: finger)
                let bubble: CGRect = .init(
                    x: center.x - Self.size.half,
                    y: center.y - Self.size.half,
                    width: Self.size,
                    height: Self.size
                )
                #expect(!bubble.contains(finger), "\(finger)")
                #expect(inside.contains(bubble), "\(finger)")
            }
        }
    }
}
