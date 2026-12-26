import QuartzCore

extension CATransaction {
    /// Runs changes of layers without the animations that they have by default.
    static func withoutAnimation(_ change: () -> Void) {
        begin()
        setDisableActions(true)
        change()
        commit()
    }
}
