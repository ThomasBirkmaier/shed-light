---
id: ca7efdc7-2cd6-40ab-801c-ded7c1eb9015
type: system-requirement
status: obsolete
title: Mark sections with the same beat
rationale: A drummer who sees that two sections share a beat has less to learn. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: t6j8
    text: Given sections with a beat, another beat and the first beat again, when the app opens the song, then they have the letters A, B and A.
  - key: cj52
    text: Given two sections with the same kick and snare, one on the hi-hat and one on the ride, when the app opens the song, then both have the letter A.
  - key: gxzp
    text: Given a section without strokes before one with a beat, when the app opens the song, then the first one has no letter and the second one the letter A.
  - key: rbs5
    text: Given a song with more than 26 beats, when the app opens it, then the 26th beat has the letter Z and the 27th the letter A.
  - key: fvb2
    text: Given two sections whose bars share exactly 75 percent of their strokes on kick and snare, when the app opens the song, then they have the letters A and B.
  - key: ydmq
    text: Given a section with only a hi-hat and one with only toms, when the app opens the song, then they have the letters A and B.
  - key: vd7f
    text: Given two sections with the same snare whose bars share 9 of 11 strokes on the kick, when the app opens the song, then both have the letter A.
verification-method: test
derives-from:
  - { id: 3c4100fc-0b90-48a7-950b-15b0b9aa92c6, version: n2:1b8796b88b792ead, title: Find the hard places of a song }
---

The app must give sections whose bars share more than 75 percent of their strokes on kick and snare the same letter. In a bar without kick and snare, the strokes on the toms count.
