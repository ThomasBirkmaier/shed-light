---
id: f1c04d0c-56cb-4f56-8edb-63cf8ace2a87
type: system-requirement
status: draft
title: Compare strokes as they sound
rationale: No drummer strikes exactly on the grid, and a program can shift strokes on purpose. The difference is too small to hear a different rhythm. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: hw2w
    text: Given two phrases with equal fills at 120 quarter notes per minute, when all strokes of the first phrase come 14 milliseconds late and those of the second one 17 milliseconds, then the app proposes both fills, and the second one refers to the first one.
  - key: x1d9
    text: Given two sections with the same beat at 120 quarter notes per minute, when all strokes of the first section come 14 milliseconds late and those of the second one 17 milliseconds, then both have the letter A.
  - key: pjcv
    text: Given a song with two full bars, when its last stroke comes 5 milliseconds before the start of bar 3, then the song has 3 bars.
verification-method: test
derives-from:
  - { id: 3c4100fc-0b90-48a7-950b-15b0b9aa92c6, version: n2:1b8796b88b792ead, title: Find the hard places of a song }
---

The app must treat two strokes of a drum in different bars as the same if their distances from the start of their bars differ by less than a sixty-fourth note, and count a stroke less than half of that before a bar line to the bar after it.
