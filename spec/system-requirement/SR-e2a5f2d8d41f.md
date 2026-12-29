---
id: a502b4e3-0a64-45f7-b127-e2a5f2d8d41f
type: system-requirement
status: draft
title: Show the music in a single row
rationale: In more than one row, a fill would break into two lines, and the eye would have to jump in the middle of it. A row without pages can stand wherever the drummer needs it.
requirement-type: functional
acceptance-criteria:
  - key: vzww
    text: Given a song, when it is laid out, then each of its bars stands once and without a gap beside the one before it, and all have the same scale.
  - key: yd8r
    text: Given a song in 4/4 on an iPhone on its side, when the song opens, then more than three bars are in view, and more of them if the drummer wants smaller notes.
  - key: rf32
    text: Given a song in 4/4 on an upright iPhone, when the song opens, then more than three bars are in view.
  - key: pw9z
    text: Given a loop of three bars or of the whole song, when it repeats, then all of its bars are in view, and in the first case also a little of the bars beside it.
  - key: kx3v
    text: Given a loop of one bar, when it repeats, then it does not fill the view, and the rest of the room shows more of the bars beside the loop.
  - key: t7wd
    text: Given a loop of the first bar, when it repeats, then the view starts with the start of the song.
  - key: mdk1
    text: Given a song, when the drummer makes the notes as large or as small as possible, then about one bar or the whole song is in view.
  - key: dyx7
    text: Given a part of the song, when it is in view, then the bars that reach into this part are drawn.
  - key: q7c3
    text: Given a fill whose last hit leads to a hit in the next bar, when both bars are in view, then the way of the hands goes over the bar line.
  - key: c5rj
    text: Given bars that become narrower, when the numbers of their beats have no room any more, then the numbers go.
  - key: pbq8
    text: Given an even chain of 36 kicks in triplets of eighth notes, when it is drawn in the style with blocks in any size of the notes, then all of its kicks have the same color.
verification-method: test
derives-from:
  - { id: 037ab4b0-f1e0-4dc9-8c20-0a4c04d0b30f, version: n2:9d845e9ec90efab5, title: See at a glance what to play }
supersedes:
  - { id: b94cc7a2-16c7-44a9-a78e-ef4e0aebde7b, version: n2:412e65be94bbd912, title: Let the notes run on request }
---

The notes must stand in a single row in which each bar stands once and in the same scale beside the one before it. The row must be able to show any part of the song, from about one bar to the whole song. As long as the drummer does not change it, the notes must be large enough to read them from an arm away, and a loop must be in view as a whole.
