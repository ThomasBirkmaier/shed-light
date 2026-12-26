---
id: a502b4e3-0a64-45f7-b127-e2a5f2d8d41f
type: system-requirement
status: draft
title: Show the music in a single row
rationale: In more than one row, a fill would break into two lines, and the eye would have to jump in the middle of it. The numbers are assumed to be what a drummer reads from an arm away.
requirement-type: functional
acceptance-criteria:
  - key: yd8r
    text: Given a song in 4/4 and a stage 830 points wide, when the song is laid out, then the first row shows the first three bars.
  - key: rf32
    text: Given a song in 4/4 and a stage 412 points wide, when the song is laid out, then the first row shows the first two bars.
  - key: pw9z
    text: Given a loop of three bars in 4/4 and a stage 830 points wide, when the loop is laid out, then a single row shows it over the whole width of the stage.
  - key: n8ns
    text: Given a loop of four bars in 4/4 and a stage 830 points wide, when the loop is laid out, then a single row shows it.
  - key: mdk1
    text: Given a song in 4/4, a stage 830 points wide and a drummer who has chosen two bars, when the song is laid out, then the first row shows the first two bars.
  - key: qxhn
    text: Given a song that plays and whose first row shows two bars, when the third bar has played for half a second, then the notes of the third bar stand on the stage, and the first row is gone.
verification-method: test
derives-from:
  - { id: 037ab4b0-f1e0-4dc9-8c20-0a4c04d0b30f, version: n2:9d845e9ec90efab5, title: See at a glance what to play }
---

The note view must show the music in a single row of whole bars that fills the width of the stage. The row holds as many bars as leave each sixteenth note at least 14 points on a stage at least 560 points wide, and 10 points on a narrower one, but one bar at least. A loop that leaves each sixteenth note at least 72 % of that width stands in the row as a whole. If the drummer has chosen a number of bars, the row holds that many. When the song goes on beyond the row, the next one takes its place within half a second.
