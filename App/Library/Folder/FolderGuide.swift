/// The text in the folder of the app that says how to add songs.
nonisolated enum FolderGuide {
    /// The name of the file.
    static let fileName: String = "How to add songs.txt"

    /// The content of the file.
    static let text: String = """
        While ShedLight is open on your iPhone, it takes the songs in this folder by itself
        and keeps them up to date.

        Export the files of a song straight into it:

            My Song.mid             the drums as MIDI, with the tempo and the markers
            My Song no drums.wav    the recording without the drums
            My Song Drums.wav       the recording of the drums alone, if you want it

        Files with the same name belong together. If the names do not fit, ShedLight listens in
        which recording the strokes of the MIDI file sound, and whether it holds the drums
        alone or the whole song.

        MP3 and other audio files work as well. Turn the metronome of your music program
        off before you export a recording, because ShedLight makes the click itself. Export
        both recordings from the start to the end of the song, so that they fit together.

        You need no folders: the artist, the album and the cover of a song are those in the
        tags of its recording. If you make a folder for an album, the name of the folder
        counts instead.

        After a change, export the song again under the same names and replace the files.
        ShedLight then takes the new version and keeps your loops and the covers you chose.

        A drum map of Addictive Drums 2 (.AD2Map) holds for all songs, or for the songs of
        its folder if you put it into one.

        Taking a file out of this folder does not delete the song in ShedLight.

        """
}
