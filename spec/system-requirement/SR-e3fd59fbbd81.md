---
id: 3ae5ea68-87f4-473e-b74c-e3fd59fbbd81
type: system-requirement
status: approved
title: Take new versions from the folder
rationale: The drummer exports under the same name as before, and the loops of the song stay useful after a correction.
requirement-type: functional
acceptance-criteria:
  - key: v2h1
    text: Given a song from the folder, when one of its files gets new content, then the song gets this file and keeps the others.
  - key: frns
    text: Given a song without a recording of the drums, when one with the name of the song comes into its folder, then the song gets it.
  - key: jv0x
    text: Given a song whose recording is "Song.mp3", when "Song.wav" comes into its folder later, then the song gets the new recording.
  - key: pg1c
    text: Given a song whose recording is called "Song without drums", when "Song" comes into its folder later, then the song keeps its recording.
  - key: jj1j
    text: Given the only song of a folder, when a recording with another name comes and the old recording is gone, then the song keeps its recording, because the new one can belong to the next song.
  - key: d0br
    text: Given the only song of a folder, when a recording with another name comes and the old recording is still there, then the song keeps its recording.
  - key: ftfy
    text: Given a folder with a single song whose files are all gone, when the files of another song come, then the library gets a second song.
  - key: shvw
    text: Given a song whose recording the drummer has renamed from "Song" to "Song Drums", when a new recording "Song" comes, then the song gets this one for the band and the renamed one for the drums.
  - key: m7n2
    text: Given a song that has its own MIDI file instead of the one it had before, when a recording with the name of the old MIDI file comes, then the library gets a second song with these two files.
  - key: k9t9
    text: Given a recording that a song has left for another one, when the drummer exports it anew and its name belongs to another song by now, then only this other song gets it.
  - key: bszq
    text: Given a MIDI file "Song Drums" and the recordings "Song" and "Song Drums", when they come in any order, then the last one becomes the drums of the song.
  - key: swf3
    text: Given a song that has its own MIDI file instead of the one it had before, when the drummer exports the old MIDI file with its other name anew, then the song keeps its files, and the exported file waits for its recording.
  - key: kwtf
    text: Given two songs without drums, one song that has its drums, or one whose files are all gone, when a recording that is only called "Drums" comes into their folder, then no song gets it.
  - key: m7gv
    text: Given two songs whose recordings have the same name, when a recording of the drums with this name comes, then neither song gets it.
  - key: f8pd
    text: Given the only song of a folder, without a recording of the drums, when a recording that is only called "Drums" comes into this folder, together with its files or later, then the song gets it as its drums.
  - key: p9tq
    text: Given a song that took "Song" while its recording "Song without drums" was missing in the folder, when "Song without drums" is there again, then the song returns to it, because its name says that it lacks the drums.
  - key: gf4c
    text: Given a song whose MIDI file is called "Song Drums", when a MIDI file "Song" comes into its folder later, then the song gets the new MIDI file.
  - key: kyxw
    text: Given a song that took "Song Drums" in the place of its drums "Drums", when the drummer exports "Drums" anew, then the song gets this recording as its drums again.
verification-method: test
derives-from:
  - { id: ff089f9e-f598-43fd-aab2-f40ed3240bdb, version: n2:12b5bd9644291c90, title: Have each new export on the iPhone }
based-on:
  - { id: 44f999e5-e35b-4e2d-957c-6c8e0cc8674a, version: n2:17e2f94e0bd59eeb, title: Folder of the app in iCloud Drive }
status-version: n2:be9b415d051710fd
---

The app must put a changed or added file of a song in the folder in the place of the file that the song has for the same part. The parts of a song are the MIDI file, the recording of the band and the recording of the drums.
