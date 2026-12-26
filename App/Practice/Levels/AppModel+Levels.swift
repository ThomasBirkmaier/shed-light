extension AppModel {
    /// The parts of the open song whose loudness the drummer can change.
    var levelParts: [LevelPart] { LevelPart.all(hasDrums: studio?.hasDrums == true) }
}
