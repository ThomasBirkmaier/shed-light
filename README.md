# ShedLoop

ShedLoop is an iPhone practice app for drummers. It plays a song with a click,
shows its MIDI drum part, loops fills and sections on the bar grid with a run-up,
and slows the song down. The notes always show what the headphones play, also
over Bluetooth. The drums sound only where the drummer or the recording plays
them.

## Add a song

A song needs its audio file and the MIDI file with its drums. The drums can also
have an audio file of their own, which is called like the song with "Drums" at
the end; they then have a loudness of their own. Both audio files start at the
same moment. The MIDI file can start later: the app finds its place and puts
empty bars before it. In the app, tap the list of the songs at the top left, then
the plus, and choose the files together. Files with the same name belong
together, and a folder becomes an album. AirDrop works as well.

Markers in the MIDI file become the sections of the song. The app suggests the
fills, and it reads drum maps of Addictive Drums 2.

## Build

The app needs iOS 26 and is built with Xcode 27.2:

1. Open `ShedLoop.xcodeproj`.
2. Choose the scheme ShedLoop and a simulator, then run it.

`scripts/build-app.sh test build` builds and tests the app in the simulator, as
the checks do. `CLAUDE.md` lists every other check.
