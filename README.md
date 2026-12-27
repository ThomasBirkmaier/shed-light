# ShedLoop

ShedLoop is an iPhone practice app for drummers. It plays a song with a click,
shows its MIDI drum part, loops fills and sections on the bar grid with a run-up,
and slows the song down. The notes always show what the headphones play, also
over Bluetooth. The drums sound only where the drummer or the recording plays
them.

## Add a song

A song needs its audio file and the MIDI file with its drums. The drums can also
have an audio file of their own, and then a loudness of their own. Both audio
files start at the same moment. The MIDI file can start later: the app finds its
place and puts empty bars before it.

The app has a folder of its own in iCloud Drive, called ShedLoop. Export the
files of a song straight into it, and the song comes into the open app by
itself, as soon as iCloud has brought the files to the iPhone. After a change,
export it again under the same names: the app takes the new version and keeps
your loops. Files with the same name belong together. If the names do not fit,
the app listens in which recording the strokes of a MIDI file sound, and whether
it holds the drums alone or the whole song. Title, artist, album, track and cover
come from the tags of the recording, and a folder that you make in there becomes
an album. If you rename or move files, their song goes along. iOS gives a closed
app no certain moment for such work, so the app catches up when you open it. A
song never goes away because its files do.

Export from Logic Pro like this:

1. Turn the metronome off, because ShedLoop makes the click itself. Turn Cycle mode
   off and select nothing, so that every bounce covers the whole song.
2. Mute the drums and choose File > Bounce. Turn "Add to Project" off, because
   Logic otherwise refuses to replace the file later. Save it as `My Song` in the
   folder ShedLoop. For an MP3 file, "ID3 Settings" in the same window takes the
   title, the artist, the album and the track.
3. If you want the drums as well, bounce them alone as `My Song Drums`.
4. Drag the left edge of the MIDI region of the drums to the start of the
   project, 1 1 1 1. Logic otherwise puts all markers, tempos and time signatures
   from before the region on its first beat. Then select the region and choose
   File > Export > Selection as MIDI File. Save it as `My Song` in the same folder.

Logic offers the last folder again for the next bounce. When it asks, click
Replace. Keep the Logic project itself in another place.

You can also add files by hand: tap the plus in the library, then Add songs, and
choose the files together. The app listens to them and shows which one it takes
for the song, for the drums and for the notes. Tap a line to choose another file.
The names can be anything.

An album or a song can also have a cover from your photos or files: tap Edit on
its page. A new export never replaces it. A song without any picture gets a cover
that the app draws from its notes.

Markers in the MIDI file become the sections of the song. The app suggests the
fills, and it reads drum maps of Addictive Drums 2.

## Report a problem

If something does not work, open an
[issue](https://github.com/ThomasBirkmaier/shed-loop/issues/new/choose).
[CONTRIBUTING.md](CONTRIBUTING.md) says what to do if you want to change the app.

## Build

The app needs iOS 26 and is built with Xcode 27.2:

1. Open `ShedLoop.xcodeproj`.
2. Choose the scheme ShedLoop and a simulator, then run it.

`scripts/build-app.sh test build` builds and tests the app in the simulator, as
the checks do. `CLAUDE.md` lists every other check.

## License

ShedLoop is licensed under the [Apache License 2.0](LICENSE). The libraries in it
keep their own licenses, which [THIRD-PARTY.md](THIRD-PARTY.md) lists. The name
ShedLoop and the icon of the app are not part of the license: an app made from
this code needs its own.

Copyright (c) 2026 Thomas Birkmaier. See [NOTICE](NOTICE).
