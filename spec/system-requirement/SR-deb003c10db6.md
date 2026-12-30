---
id: f5601d69-b99d-4397-aed6-deb003c10db6
type: system-requirement
status: approved
title: Take back a shift of the strokes
rationale: A shift by mistake must not cost the place that the app found. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: jn7n
    text: Given a song at 160 quarter notes per minute whose strokes nobody moved, when the drummer moves them 1 beat earlier and 82 milliseconds later, then the song tells a shift of 293 milliseconds earlier; before, it tells none.
  - key: nhb2
    text: Given a song whose place in the recording is measured, likely, not found or not compared yet, when the drummer moves its strokes 1 bar later and 10 milliseconds earlier, the app stores the song and opens it again, and the drummer takes the shifts back, then the strokes, the added section starts and what the song tells about its place are as before.
  - key: qj17
    text: Given a loop that plays, when the drummer moves the strokes 10 milliseconds later and takes this back, then the music goes on.
  - key: t1r6
    text: Given a song whose place in the recording is likely or not found, when the drummer confirms it, then the strokes stay where they are, and the song tells that the drummer set their place.
  - key: std6
    text: Given strokes that the drummer moved 10 milliseconds later than the app found them, when a new version of the recording has them 2 seconds later or at the same place, and the drummer takes the shift back, then they are where the app found them in the new version.
  - key: x006
    text: Given a song whose strokes nobody moved, when the drummer takes back a shift, then nothing changes.
  - key: t31j
    text: Given notes that the drummer has shifted, when the drummer looks at the song, then the app tells the whole shift and offers to take it back; given a place that the drummer has only confirmed, then it says so.
verification-method: test
derives-from:
  - { id: 0be16d21-160c-451c-b5ce-3fca846d363a, version: n2:e9f0d5b1c3a6c4bf, title: Practise a song from the own music program }
status-version: n2:790815f897cb0973
---

The app must tell how far the drummer moved the strokes of a song, and let the drummer take back all shifts at once. A drummer who finds the place right that the app is not sure about must be able to confirm it.
