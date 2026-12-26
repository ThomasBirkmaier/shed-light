/// The folder of the app in iCloud Drive.
extension AppModel {
    /// Makes sure that iCloud Drive shows the folder of the app, or tells why that did not work.
    func show(_ folder: CloudFolder) async {
        do {
            try await folder.open()
        } catch {
            problem = Problem(title: "ShedLoop could not create its folder in iCloud Drive", error: error)
        }
    }
}
