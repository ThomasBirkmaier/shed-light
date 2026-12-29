import PracticeCore

extension Song {
    /// Returns the name of a section; sections with the same name get a number.
    ///
    /// They skip a number that a marker has already, so that no two sections have one name.
    func name(of section: Section) -> String {
        guard let name: String = section.name else {
            return "Part \(section.index + 1)"
        }
        let markers: [String] = sections.compactMap(\.name)
        guard markers.count(where: { marker in marker == name }) > 1 else {
            return name
        }
        // As many names as sections can be taken, and as many must be left.
        let names: [String] = (1...sections.count + markers.count).map { number in "\(name) \(number)" }
        return names.filter { numbered in !markers.contains(numbered) }[section.occurrence - 1]
    }
}
