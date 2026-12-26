/// The text in the folder of the app that says how to add songs.
nonisolated enum FolderGuide {
    /// The name of the file.
    static let fileName: String = "How to add songs.txt"

    /// The content of the file.
    static let text: String = """
        ShedLoop takes the songs in this folder by itself.

        Export the files of a song straight into it:

            My Song.mid             the drums as MIDI, with the tempo and the markers
            My Song no drums.wav    the recording without the drums
            My Song Drums.wav       the recording of the drums alone, if you want it

        Each folder in here is an album. Put songs that belong together into one.

        After a change, export the song again under the same names. ShedLoop then takes
        the new version and keeps your loops.

        """
}
