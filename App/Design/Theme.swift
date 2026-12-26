import CoreFoundation

/// The measures of the screens in points, so that the look of the app changes in one place.
///
/// The colors stand in the asset catalog.
nonisolated enum Theme {
    /// The sizes of the texts.
    enum TextSize {
        /// A notice that a drummer reads from the kit.
        static let notice: CGFloat = 38
        /// The tempo.
        static let tempo: CGFloat = 28
        /// The section that plays, and the title of a menu.
        static let title: CGFloat = 23
        /// The main words on a button.
        static let button: CGFloat = 20
        /// The words beside something larger.
        static let detail: CGFloat = 17
        /// The names in the song line.
        static let ribbon: CGFloat = 15
        /// The names of the settings.
        static let setting: CGFloat = 16
        /// An explanation in a menu.
        static let note: CGFloat = 14
    }

    /// The smallest size of something that a finger has to hit.
    static let touchSize: CGFloat = 44
    /// The space between two parts of a screen.
    static let spacing: CGFloat = 6
    /// The space between two parts that belong together.
    static let smallSpacing: CGFloat = 4
    /// The space between a screen and its edge where the display has no safe area of its own.
    static let margin: CGFloat = 14
    /// The rounding of a small shape.
    static let smallRadius: CGFloat = 6
    /// The opacity of what steps back while the song plays.
    static let restingOpacity: Double = 0.4
    /// The opacity of the bars under the finger.
    static let selectionOpacity: Double = 0.18
    /// The width of a menu.
    static let menuWidth: CGFloat = 392
    /// The rounding of a menu.
    static let menuRadius: CGFloat = 24
    /// The space between the content of a menu and its edge.
    static let menuPadding: CGFloat = 18
    /// The height of the control for a setting.
    static let choiceHeight: CGFloat = 36
    /// The space between the control for a setting and its chosen part.
    static let choiceInset: CGFloat = 2
    /// The space beside the word of a choice.
    static let choicePadding: CGFloat = 10
    /// The rounding of the control for a setting.
    static let choiceRadius: CGFloat = 10
    /// The opacity of the ground of a control.
    static let controlOpacity: Double = 0.08
    /// The opacity of the chosen part of a control.
    static let chosenOpacity: Double = 0.18
}
