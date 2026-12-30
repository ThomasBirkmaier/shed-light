---
id: 730bc0bb-649d-4c21-aad3-a00bcc208e6b
type: system-requirement
status: approved
title: Keep the places of a MIDI file
rationale: A stroke at another place would no longer fit the recording.
requirement-type: functional
acceptance-criteria:
  - key: n5px
    text: Given a file with 480 ticks in a quarter note and a snare stroke at tick 720, when the app imports it, then the song has one snare stroke 1.5 quarter notes after the start of the file.
  - key: k3z2
    text: Given a file whose first stroke is 4 quarter notes after its start, when the app imports it, then the song has that stroke 4 quarter notes after the start of the file.
  - key: bvnf
    text: Given a file with tempo, time signature and marker in one track and strokes in two others, when the app imports it, then the song has all of them.
  - key: dp79
    text: Given a file in which strokes share their first byte, when the app imports it, then the song has each of these strokes.
  - key: p2k5
    text: Given a file with texts, system messages, pedal movements and unknown chunks before a stroke, when the app imports it, then the song has the stroke at its place.
  - key: dg63
    text: Given files with 24, 96, 480 and 960 ticks in a quarter note and a stroke after 1.25 quarter notes, when the app imports them, then the stroke of each song is less than a hundredth of a quarter note away from that place.
verification-method: test
derives-from:
  - { id: 0be16d21-160c-451c-b5ce-3fca846d363a, version: n2:e9f0d5b1c3a6c4bf, title: Practise a song from the own music program }
status-version: n2:fdf26afd644c5226
---

The app must place every stroke, tempo, time signature and marker of a MIDI file as far from the start of the file as the file says.
