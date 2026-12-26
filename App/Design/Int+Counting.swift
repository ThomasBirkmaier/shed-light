extension Int {
    /// Puts the number before a noun.
    ///
    /// - Parameter noun: The noun in the singular; its plural must end with a plain s.
    /// - Returns: Words such as `1 fill` or `3 fills`.
    func counting(_ noun: String) -> String {
        "\(self) \(noun)\(self == 1 ? "" : "s")"
    }
}
