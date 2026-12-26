import SwiftUI

/// A plain bar that shows how large a value is; a finger that changes it makes the bar thicker.
struct ValueBar: View {
    /// The measures of the bar in points unless a comment says otherwise.
    private enum Metrics {
        static let thickness: CGFloat = 4
        static let draggedThickness: CGFloat = 10
        static let lineWidth: CGFloat = 1
        /// The length of the line at a marked value, across the bar.
        static let notchLength: CGFloat = 14
        /// How much of the red the bar of a silent part keeps.
        static let mutedOpacity: Double = 0.5
        /// How long the bar needs to get thicker, in seconds.
        static let growthTime: TimeInterval = 0.15
    }

    /// The value from 0 to 1.
    let share: Double
    /// Another value that a small line marks, or nothing.
    let notch: Double?
    /// The direction in which the value grows: to the right or up.
    let axis: Axis
    /// Tells whether the value belongs to a silent part; then the bar is red and pale.
    let isMuted: Bool
    /// Tells whether a finger changes the value.
    let isDragged: Bool

    var body: some View {
        GeometryReader { geometry in
            let length: CGFloat = axis == .horizontal ? geometry.size.width : geometry.size.height
            let thickness: CGFloat = isDragged ? Metrics.draggedThickness : Metrics.thickness
            ZStack(alignment: axis == .horizontal ? .leading : .bottom) {
                part(length: length, thickness: Metrics.lineWidth)
                    .foregroundStyle(.faintInk)
                part(length: max(thickness, length * share), thickness: thickness)
                    .foregroundStyle(isMuted ? .mutedRed : .ink)
                    .opacity(isMuted ? Metrics.mutedOpacity : 1)
                    .animation(.easeOut(duration: Metrics.growthTime), value: isDragged)
                if let notch: Double {
                    part(length: Metrics.lineWidth, thickness: Metrics.notchLength)
                        .foregroundStyle(.mutedInk)
                        .offset(
                            x: axis == .horizontal ? length * notch : 0,
                            y: axis == .vertical ? -length * notch : 0
                        )
                }
            }
            .frame(
                maxWidth: .infinity, maxHeight: .infinity, alignment: axis == .horizontal ? .leading : .bottom
            )
        }
        .accessibilityHidden(true)
    }

    /// A round piece of the bar.
    private func part(length: CGFloat, thickness: CGFloat) -> some View {
        Capsule()
            .frame(
                width: axis == .horizontal ? length : thickness,
                height: axis == .horizontal ? thickness : length
            )
    }
}
