---
id: cff24daf-33af-4873-8ca4-1b59a4fec05e
type: system-requirement
status: approved
title: Replace the files at the song itself
rationale: A drummer who corrects the drums looks for the way at the song, not at the place for new songs. An export often has another name than the one before, such as a date or the word "final".
requirement-type: functional
acceptance-criteria:
  - key: hr8f
    text: Given a song with a recording and a section that the drummer added, when the drummer replaces only the MIDI file by one with another name, then the song has the new notes and still its title, its recording, its section and its tempo.
  - key: c054
    text: Given a song with a recording and a section that the drummer added, when the drummer replaces only the audio file, then the song has the new recording and still its notes and its section, and the app has measured again how late the audio starts.
  - key: hsy2
    text: Given a song that waits for a new version, when a second MIDI file comes, then this file takes the place of the first one, whatever its name is.
  - key: pdyg
    text: Given a song with a drum map of its own, when the drummer names the drum of a new key, then the key joins this drum map, and the drum map for all songs stays the same.
  - key: jkfh
    text: Given a song that waits for a new version, when a file comes from another app, then it counts for this song.
  - key: vgk1
    text: Given a song that waits for a new version, when another file comes, then the app keeps the title that the drummer entered and the drums that the drummer named.
  - key: y051
    text: Given a song with a recording and notes, when the drummer looks at its files, then the app names both files, tells what each is for, and says that the drums have none; when the drums get a recording of their own, then the app names it, too, and tells that the other recording is for the song without drums.
  - key: fxgm
    text: Given a song in the library, when one of its files is replaced by a file with another name, then the song knows the new name of this file and still the names of its other files.
  - key: mvqr
    text: Given a song in the library, when the drummer chooses an audio file as the recording of its drums, then the file takes the place of the drums, whatever its name says.
  - key: w7rd
    text: Given the page of a song, when the drummer practices with a new file from there and opens the library again, then the library shows its first page.
verification-method: test
derives-from:
  - { id: 0be16d21-160c-451c-b5ce-3fca846d363a, version: n2:e9f0d5b1c3a6c4bf, title: Practise a song from the own music program }
status-version: n2:941ed8a0a5ee62c1
---

The app must show which files a song has and what each of them is for, and let the drummer replace each file at the song itself, whatever the names of the new files are. It must show what the new files hold before they count. What the drummer does not replace stays, and so do the title, the changes, the tempo and a drum map of the song.
