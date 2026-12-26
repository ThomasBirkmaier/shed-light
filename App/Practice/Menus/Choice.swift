/// One of the values that a drummer can choose for a setting.
struct Choice<Value: Hashable> {
    /// The words that the drummer reads.
    let title: String
    /// The value.
    let value: Value
}
