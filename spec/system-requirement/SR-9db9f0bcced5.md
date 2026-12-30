---
id: 85b3018d-b226-46b2-869f-9db9f0bcced5
type: system-requirement
status: approved
title: Change the drums of the keys later
rationale: Songs come from different drum programs, and a wrong drum often shows up only while the song plays. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: r02b
    text: Given a song in the library, when the drummer chooses the china for its key 60 in the map for all songs, then the song has a stroke on the china as soon as it opens again.
  - key: bycw
    text: Given a song with a drum map of its own, when the drummer changes the map for all songs, then the strokes of this song stay on their drums.
  - key: g915
    text: Given a song with a drum map of its own, when the drummer turns this map off, then the song uses the map for all songs again.
  - key: jjtk
    text: Given a song with two strokes on key 60, when the drummer opens its drum map, then the app names each key of the song with the number of its strokes.
  - key: f4cm
    text: Given a file with another content, when the drummer reads it as a drum map, then the map stays as it is and the app tells the name of the file.
verification-method: test
derives-from:
  - { id: 0be16d21-160c-451c-b5ce-3fca846d363a, version: n2:e9f0d5b1c3a6c4bf, title: Practise a song from the own music program }
status-version: n2:75a14092325cc6fb
---

The app must let the drummer change the drum of each key for all songs, or give a single song a drum map of its own that a change for all songs leaves as it is, and take both from a drum map file of Addictive Drums 2.
