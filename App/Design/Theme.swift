import CoreFoundation

/// The measures of the screens in points, so that the look of the app changes in one place.
///
/// The colors stand in the asset catalog.
nonisolated enum Theme {
    /// The sizes of the texts.
    enum TextSize {
        /// The title of a list.
        static let title: CGFloat = 20
        /// The main words on a button.
        static let button: CGFloat = 17
        /// The usual size.
        static let body: CGFloat = 15
        /// The words beside something larger, and the heading of a group.
        static let detail: CGFloat = 14
        /// The words of a choice, and an explanation.
        static let choice: CGFloat = 13
    }

    /// The smallest size of something that a finger has to hit.
    static let touchSize: CGFloat = 44
    /// The space between two parts of a screen.
    static let spacing: CGFloat = 6
    /// The space between two parts that belong together.
    static let smallSpacing: CGFloat = 4
    /// The space between two groups of controls.
    static let margin: CGFloat = 14
    /// The space between the content of an upright screen and its edge.
    static let screenMargin: CGFloat = 20
    /// The opacity of a button that does nothing now.
    static let restingOpacity: Double = 0.4
    /// The height of the control for a setting.
    static let choiceHeight: CGFloat = 31
    /// The space between the control for a setting and its chosen part.
    static let choiceInset: CGFloat = 2
    /// The space beside the word of a choice.
    static let choicePadding: CGFloat = 9
    /// The rounding of the control for a setting.
    static let choiceRadius: CGFloat = 8
}
