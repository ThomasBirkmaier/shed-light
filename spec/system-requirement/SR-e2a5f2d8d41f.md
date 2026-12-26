---
id: a502b4e3-0a64-45f7-b127-e2a5f2d8d41f
type: system-requirement
status: draft
title: Show the music in a single row
rationale: In more than one row, a fill would break into two lines, and the eye would have to jump in the middle of it. A row without pages can stand wherever the drummer needs it. The numbers are assumed to be what a drummer reads from an arm away.
requirement-type: functional
acceptance-criteria:
  - key: vzww
    text: Given a song, when it is laid out, then each of its bars stands once and without a gap beside the one before it, and all have the same scale.
  - key: yd8r
    text: Given a song in 4/4 and a stage 654 points wide on an iPhone on its side, when the song opens, then the stage has room for more than three bars, and for more of them if the drummer wants smaller notes.
  - key: rf32
    text: Given a song in 4/4 and a stage 420 points wide on an upright iPhone, when the song opens, then the stage has room for more than three bars.
  - key: pw9z
    text: Given a loop of three bars or of the whole song, when it repeats, then all of its bars are in view, and in the first case about a quarter of a bar on each side.
  - key: kx3v
    text: Given a loop of one bar on an iPhone on its side, when it repeats, then a sixteenth note is 17 points wide, and the rest of the stage shows more of the bars beside the loop.
  - key: t7wd
    text: Given a loop of the first bar, when it repeats, then the stage starts with the start of the song.
  - key: mdk1
    text: Given a song, when the drummer makes the notes as large or as small as possible, then the stage shows about one bar or the whole song.
  - key: dyx7
    text: Given a part of the song, when the stage shows it, then the bars that reach into this part are drawn.
  - key: q7c3
    text: Given a fill whose last hit leads to a hit in the next bar, when the hand path shows both bars, then the line of the hands joins the two hits.
  - key: c5rj
    text: Given bars that become narrower, when the numbers of their beats have no room any more, then the stage leaves the numbers out.
verification-method: test
derives-from:
  - { id: 037ab4b0-f1e0-4dc9-8c20-0a4c04d0b30f, version: n2:9d845e9ec90efab5, title: See at a glance what to play }
supersedes:
  - { id: b94cc7a2-16c7-44a9-a78e-ef4e0aebde7b, version: n2:412e65be94bbd912, title: Let the notes run on request }
---

The note view must show the music in a single row in which each bar stands once and in the same scale beside the one before it. The row must be able to show any part of the song, from about one bar to the whole song. As long as the drummer does not change it, a sixteenth note of the whole song must be about 10 points wide on an iPhone on its side and 7 points on an upright one, and a loop must be in view as a whole with about a quarter of a bar on each side.
