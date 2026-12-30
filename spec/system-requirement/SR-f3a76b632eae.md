---
id: e571bbad-e953-4480-b367-f3a76b632eae
type: system-requirement
status: approved
title: Tell the drums from the song by the name
rationale: Music programs name each export after the project and its part, and drummers add short notes such as "w/o click". A search for the word "drums" alone would take "Song without drums" for the drums.
requirement-type: functional
acceptance-criteria:
  - key: zrbj
    text: Given "My Song.mid" and recordings such as "My Song Drums", "Drums - My Song" or "My Song (Drums)" beside "My Song", "My Song no drums", "My Song wo Drums" or "My Song w/o Drums", when they come in together, then the first kind holds the drums and the second kind the song.
  - key: rcwq
    text: Given a file name with words for the part and for a missing click, such as "My Song (short) wo click wo drums" or "My Song (short w/o click w/o drums)", when it comes in, then the song is called "My Song (short)".
  - key: fgc3
    text: Given two songs with three files each, when all come in together, then each song gets its own drums.
  - key: h4bb
    text: Given "Bounce 1.wav", "Bounce 2.wav" and "Export.mid", when the drummer imports them together in this order and their sound says nothing, then they become one song, in which "Bounce 1.wav" is the song and "Bounce 2.wav" holds the drums.
  - key: m8fn
    text: Given a MIDI file and one recording that are both called "Drums", when they come in together, then the recording is the song.
  - key: f5g7
    text: Given two recordings with the same name in different formats, when they come in with their MIDI file, then the last one counts, and the app names the other one as left over.
  - key: xt82
    text: Given "Drums of War.mid", "Drums of War" and "Drums of War Drums", when they come in together, then the second one holds the song, the third one the drums, and the song is called "Drums of War".
  - key: j06w
    text: Given "Song.mid", "Song" and "Song no drums", when they come in together, then the last one is the song, and the app names "Song" as left over.
  - key: pgpy
    text: Given a MIDI file with another name and three recordings with the name of one song, one of everything, one without the drums and one of the drums, when they come in as the only files, then the song gets the last two, and the recording of everything is left over.
  - key: s0w0
    text: Given "Song with drums" beside "Song.mid" and "Song Drums", when they come in together, then the first one is the song, and the song is called "Song".
  - key: q4ht
    text: Given "My Song Drums" and a recording whose name says several things that it does without, such as "My Song without click and drums" or "My Song no click/drums", when both come in with "My Song.mid", then the first one holds the drums, the second one is the song, and the song is called "My Song"; "My Song w/o click Drums" still holds the drums.
  - key: xjyb
    text: Given two recordings with the same name in different formats and a MIDI file with another name, when they come in together, then the recordings do not become a song and its drums.
  - key: s22g
    text: Given two MIDI files that name the same song and one recording with its name, when they come in together, then only one of them gets the recording.
verification-method: test
derives-from:
  - { id: 0be16d21-160c-451c-b5ce-3fca846d363a, version: n2:e9f0d5b1c3a6c4bf, title: Practise a song from the own music program }
status-version: n2:981e728cbb74280d
---

The app must tell from the words at the start or at the end of a file name whether a recording holds only the drums, and which song it belongs to. If neither the names nor the sound of imported files say which one holds the drums, the recording that comes first is the song and the second one holds the drums.
