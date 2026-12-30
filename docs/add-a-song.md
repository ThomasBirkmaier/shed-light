# Add a song

A song needs two files: its recording and a MIDI file with the drums. The drums
can also have their own recording, and then their own level. Both recordings
start at the same moment. The MIDI file can start later: the app finds where it
belongs and adds empty bars before it.

The app has a folder with its name in iCloud Drive. Export the files of a song
straight into it, and the open app adds the song automatically, as soon as
iCloud has downloaded the files to the iPhone. While a song plays, new files
wait until it stops. After a change, export the song again with the same file
names: the app uses the new version and keeps your loops.

Files with the same name belong together. If the names do not match, the app
listens to find out which recording a MIDI file belongs to, and whether that
recording has only the drums or the whole song. Title, artist, album, track and
cover come from the tags of the recording, and a folder that you make in there
becomes an album. If you rename or move files, their song stays the same.

iOS does not say when a closed app may do such work, so the app catches up when
you open it. Deleting files from the folder never deletes a song from the app.

## Export from Logic Pro

1. Turn the metronome off, because the app plays its own click. Turn Cycle mode
   off and select nothing, so that every bounce covers the whole song.
2. Mute the drums and choose File > Bounce. Turn "Add to Project" off, because
   Logic otherwise refuses to replace the file later. Save it as `My Song` in
   the folder of the app. For an MP3 file, "ID3 Settings" in the same window
   takes the title, the artist, the album and the track.
3. If you want the drums as well, bounce them alone as `My Song Drums`.
4. Drag the left edge of the MIDI region of the drums to the start of the
   project, 1 1 1 1. Logic otherwise puts all markers, tempos and time
   signatures from before the region on its first beat. Then select the region
   and choose File > Export > Selection as MIDI File. Save it as `My Song` in
   the same folder.

Logic offers the last folder again for the next bounce. When it asks, click
Replace. Keep the Logic project itself in another place.

## Add files by hand

You can also add files by hand: tap the plus in the library, then Add songs, and
choose the files together. The app listens to them and shows which one it uses
for the song, for the drums and for the notes. Tap a line to choose another file.
The files can have any name.

## Covers, sections and fills

An album or a song can also have a cover from your photos or files: tap Edit on
its page. A new export never replaces it. A song without any picture gets a cover
that the app draws from its notes.

Markers in the MIDI file become the sections of the song. The app marks the
fills by itself, and it reads drum maps from Addictive Drums 2.
