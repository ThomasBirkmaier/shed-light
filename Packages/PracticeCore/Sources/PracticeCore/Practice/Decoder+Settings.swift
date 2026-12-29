// swift-format wants the access level at the member, not at the extension.
// swiftlint:disable:next extension_access_modifier
extension Decoder {
    /// Reads one of several stored settings, so that one that the app cannot read does not have to cost the others.
    ///
    /// - Parameters:
    ///   - key: The name of the setting.
    ///   - standard: The value for a setting that is missing, as in data of an older version of the app.
    /// - Returns: The stored value or the standard one.
    /// - Throws: The error of data that hold no settings, or of a value that the app cannot read. Such a value counts
    ///   as missing instead if `userInfo` holds `true` for `PracticeSettings.skipsUnreadable`.
    public func setting<Key: CodingKey, Value: Decodable>(_ key: Key, or standard: Value) throws -> Value {
        let settings: KeyedDecodingContainer<Key> = try container(keyedBy: Key.self)
        do {
            return try settings.decodeIfPresent(Value.self, forKey: key) ?? standard
        } catch {
            let choice: Any? = PracticeSettings.skipsUnreadable.flatMap { skips in userInfo[skips] }
            guard choice as? Bool == true else {
                throw error
            }
            return standard
        }
    }
}
