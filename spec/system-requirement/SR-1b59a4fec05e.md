---
id: cff24daf-33af-4873-8ca4-1b59a4fec05e
type: system-requirement
status: draft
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
verification-method: test
derives-from:
  - { id: 0be16d21-160c-451c-b5ce-3fca846d363a, version: n2:e9f0d5b1c3a6c4bf, title: Practise a song from the own music program }
---

The app must let the drummer replace the MIDI file, the audio file or both at the song itself, whatever the names of the new files are. It must show what the new files hold before they count. What the drummer does not replace stays, and so do the title, the changes, the tempo and a drum map of the song.
