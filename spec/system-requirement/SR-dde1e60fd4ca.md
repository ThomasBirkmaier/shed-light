---
id: e29bf1ca-0905-4c4b-bec4-dde1e60fd4ca
type: system-requirement
status: approved
title: Follow every tempo of a song
rationale: A song can have a tempo of its own for every bar, and the picture must stay with the sound.
requirement-type: functional
acceptance-criteria:
  - key: bb2z
    text: Given a song with one bar of 4/4 each at 120, 60 and 240 quarter notes per minute, when the app converts the starts of bars 2 and 3 and the end, then it gets 2, 6 and 7 seconds.
  - key: xfyt
    text: Given the same song, when the app converts the seconds 0, 1, 2, 5.5, 6 and 6.75 to places and back, then each result is less than 0.1 milliseconds away from its second.
verification-method: test
derives-from:
  - { id: 0be16d21-160c-451c-b5ce-3fca846d363a, version: n2:e9f0d5b1c3a6c4bf, title: Practise a song from the own music program }
status-version: n2:ede54fd3f99c4daf
---

The app must convert between a place in the bars of a song and its second in the recording with an error of less than 0.1 milliseconds across all changes of the tempo.
