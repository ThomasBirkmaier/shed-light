/// When the click also counts between the beats.
enum OffbeatClick: String, CaseIterable, Codable {
    /// Always.
    case always = "Always"

    /// Never.
    case never = "Off"

    /// Only where the beats are far apart.
    case whenSlow = "When slow"
}
