/// The text in the folder of the app that says how to add songs.
nonisolated enum FolderGuide {
    /// The name of the file.
    static let fileName: String = "How to add songs.txt"

    /// The content of the file.
    static let text: String = """
        While ShedLight is open on your iPhone, it automatically adds the songs in this folder
        and keeps them up to date.

        Export the files of a song straight into this folder:

            My Song.mid             the drums as MIDI, with the tempo and the markers
            My Song no drums.wav    the recording without the drums
            My Song Drums.wav       the recording of the drums alone, if you want it

        Files with the same name belong together. If the names do not match, ShedLight listens
        to find out which recording belongs to the MIDI file, and whether that recording has only
        the drums or the whole song.

        MP3 and other audio files work as well. Turn off the metronome in your music
        software before you export a recording, because ShedLight plays its own click. Export
        both recordings from the start to the end of the song so that they line up.

        You do not need folders: the artist, album and cover of a song come from the tags of
        its recording. If you make a folder for an album, the name of the folder becomes the
        name of the album instead.

        After a change, export the song again with the same file names and replace the files.
        ShedLight then uses the new version and keeps your loops and the covers you chose.

        A drum map from Addictive Drums 2 (.AD2Map) applies to all songs. If you put it in a
        folder for an album, it applies only to the songs in that folder.

        Taking a file out of this folder does not delete the song in ShedLight.

        """
}
