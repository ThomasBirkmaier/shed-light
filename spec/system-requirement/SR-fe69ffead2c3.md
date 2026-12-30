---
id: 7e54104a-64a1-4599-9b08-fe69ffead2c3
type: system-requirement
status: approved
title: Read a drum map of Addictive Drums 2
rationale: Drummers with a map of their own have it in such a file and would otherwise assign every key by hand.
requirement-type: functional
acceptance-criteria:
  - key: hk0p
    text: Given a map file that assigns the strokes 1, 3, 10, 16, 22, 23 and 69 to keys, when the app reads it, then these keys are kick, snare, closed hi-hat, open hi-hat, ride bell, ride and china.
  - key: h5cb
    text: Given a map file with keys whose strokes are none, a choked cymbal and an unknown number, when the app reads it, then these keys have no instrument.
  - key: rcpc
    text: Given a file without a line that assigns a known stroke to a key from 0 to 127, when the app reads it, then it finds no drum map.
verification-method: test
derives-from:
  - { id: 0be16d21-160c-451c-b5ce-3fca846d363a, version: n2:e9f0d5b1c3a6c4bf, title: Practise a song from the own music program }
status-version: n2:718e0b389046f078
---

The app must read a drum map from a map file of Addictive Drums 2.
