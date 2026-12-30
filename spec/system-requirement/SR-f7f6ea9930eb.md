---
id: 8f1c4499-4ad8-4e6f-b6c7-f7f6ea9930eb
type: system-requirement
status: approved
title: Suggest the song of a file that has none
rationale: A file that waits without a word looks like a mistake of the app. The drummer knows the song, and the app can save most of the searching. A duty to use folders would only be one more rule that a drummer has to know.
requirement-type: functional
acceptance-criteria:
  - key: smth
    text: Given a file that belongs to no song, when the drummer opens the library, then it names the file as not assigned.
  - key: tw7r
    text: Given a recording that is as long as the recording of one song in the library or that names its title, when the names of the files do not fit, then the app suggests this song.
  - key: dtwx
    text: Given a file whose name is almost the title of one song in the library, such as "Winternacht" or "Winter Night Rough 2" for "Winter Night", but not "Long Winter Day", when it comes in, then the app suggests this song.
  - key: sh63
    text: Given a file that fits two songs equally well, when it comes in, then the app suggests none of them.
  - key: tk46
    text: Given a file that fits no song, when it comes in, then the app suggests none.
  - key: cfnf
    text: Given a MIDI file and recordings that form no song by themselves, when their names are almost the same, such as "Sunday" and "Sundy", or the strokes of the MIDI file sound in one of the recordings, then the app suggests a new song of them.
  - key: c6x3
    text: Given a suggestion for a song in the library, when the drummer accepts it, then the song gets the file and keeps its loops, and a later version of the file comes in by itself.
  - key: jm4z
    text: Given a file without a song, when the drummer chooses a song and a part, then the song gets the file for this part.
  - key: rm9y
    text: Given a playing song, when the drummer accepts a suggestion, then the app asks no more about the file, the song goes on, and the file comes in after it has stopped.
  - key: nwb0
    text: Given a file that the drummer gave to a song for a part, when the drummer exports all files of the song anew in any order, then the song keeps the chosen file for this part and leaves the one that it had before.
  - key: c4qh
    text: Given a chosen file that is still on its way or grows, when it is complete on the iPhone, then the song gets this version without another question.
  - key: vzqn
    text: Given a song that took a newer file for a part, when this file is gone from the folder, then the app shows the older one as not assigned, so that the drummer can return to it.
  - key: tj9g
    text: Given a chosen file that the app cannot read, when it comes in, then the app says why and the song stays as it is.
  - key: k0dh
    text: Given a file that the drummer gave to a song, when the drummer deletes the song before the file has come in, then the app shows the file as not assigned again.
  - key: gvpz
    text: Given a file that the drummer gave to a song for a part, when the drummer exports it anew under the same name in another audio format, then the song gets the new file for the same part.
  - key: s2tc
    text: Given several files whose recordings the app still listens to, when the drummer gives one of them to a song, then the song gets it before the app listens to the next one.
  - key: qgys
    text: Given a file that the drummer gave to a song, when a file with the name of the song that was never there before is exported after the choice, then the song gets this one.
  - key: xzh9
    text: Given a file that its song does not use because it has another one for the same part, when the drummer chooses this file, then the song gets it for this part.
  - key: jy8p
    text: Given a song with a recording of the drums alone, when a recording with the same length comes in whose name says neither the song nor the part, then the app does not suggest this song, because the drums could sound twice.
  - key: z23c
    text: Given a song that has a new file with its name in the place of a chosen one, when the drummer exports all files anew in any order, then the song keeps this new file and leaves all that it had before.
  - key: rd9q
    text: Given a chosen file, when the drummer gives it the name of the file that the song had before, then the song stays the same, and later content of the chosen file counts for this song.
  - key: bnsz
    text: Given several recordings beside a MIDI file, when neither their names nor their strokes say which one holds the drums, then the app suggests none of them as the drums.
  - key: bbst
    text: Given a suggestion for a new song with a recording of the drums, when the drummer looks at it, then it says which file that is.
  - key: htqq
    text: Given two files that the app takes as a new song because of their sound, when the drummer gives one of them to another song before the new song is in the library, then this other song gets the file, and no new song comes in.
  - key: q7by
    text: Given a MIDI file and the recordings of one song that are the only files without a song in their folder, when neither their names nor their sound fit, then the app suggests a new song of them, but takes it only after the drummer has agreed.
  - key: btz5
    text: Given a file that the drummer gave to a song and that has not come in yet, when the drummer chooses another file for the same part, then the song gets only the last one.
  - key: b8xf
    text: Given a file that the drummer gave to a song and that has not come in yet, when the app ends and starts again, then the song gets the file without another question.
  - key: zg7m
    text: Given a file that the drummer gave to a song and that has not come in yet, when the file is gone from the folder at the next start of the app, then a later file with the same name does not come into the song without a question.
verification-method: test
derives-from:
  - { id: ff089f9e-f598-43fd-aab2-f40ed3240bdb, version: n2:12b5bd9644291c90, title: Have each new export on the iPhone }
based-on:
  - { id: 44f999e5-e35b-4e2d-957c-6c8e0cc8674a, version: n2:17e2f94e0bd59eeb, title: Folder of the app in iCloud Drive }
status-version: n2:63b9c5419569365a
---

If neither the names nor the content of the files in the folder of the app say for sure which song a file belongs to, the app must show the file as not assigned, together with the most likely song. The drummer must be able to accept this suggestion with one touch, or to choose the song and the part of the song. From then on, the app must treat the file like every other file of this song.
