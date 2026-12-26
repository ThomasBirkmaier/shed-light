import Foundation

/// The version and the build number of an installed app.
struct InstalledBuild {
    /// The version that people see, such as `0.1.0`, or nothing if the bundle names none.
    let version: String?
    /// The number that tells two builds of one version apart, or nothing if the bundle names none.
    let number: String?

    /// The version and the build number as a person reads them.
    var words: String { "version \(version ?? "unknown"), build \(number ?? "unknown")" }

    /// Reads both values from the property list of a bundle.
    init(bundle: Bundle) {
        version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        number = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String
    }
}
