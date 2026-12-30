---
id: 8147c374-7932-4c7a-89fb-575fbf92b7ff
type: system-requirement
status: obsolete
title: Recognise a fill that comes again
rationale: A drummer learns the same strokes only once. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: wjw0
    text: Given a song with three fills of which the first and the third have the same strokes, when the app opens it, then only the third fill refers to another one, the first.
  - key: qctr
    text: Given three fills of which the first and the second share 95 percent of their strokes, the second and the third 91 percent and the first and the third 86 percent, when the app opens the song, then the second and the third fill refer to the first one.
  - key: hsjm
    text: Given two fills that share 75 percent of their strokes, when the app opens the song, then neither of them refers to the other one.
verification-method: test
derives-from:
  - { id: 3c4100fc-0b90-48a7-950b-15b0b9aa92c6, version: n2:1b8796b88b792ead, title: Find the hard places of a song }
based-on:
  - { id: 2b13e86b-8557-4586-80b5-f542329b906a, version: n2:426007067011649f, title: What counts as a fill }
---

The app must connect each fill with the first fill of the song that shares more than 90 percent of its strokes, directly or through another fill between them.
