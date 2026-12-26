---
id: 2f11b8ab-75b1-475b-af73-616e0d6ca7dd
type: system-requirement
status: draft
title: Let a song play on while files arrive
rationale: New files of the open song would stop it in the middle of a round, and reading a recording takes computing time from the sound. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: j0t8
    text: Given a song that plays, when new files arrive, then the library gets them only after the song has stopped.
  - key: p3zw
    text: Given the song on the screen, when the library has taken a new version of it, then the screen shows the new version and says so.
  - key: gm2v
    text: Given a song on the screen, when the library has taken files of another song, then the screen stays as it is.
  - key: rrb9
    text: Given new files in the folder and a song that plays, when the app looks into the folder, then it reads none of them until the song stops.
  - key: f1v1
    text: Given the open song that is about to open again with new files, when the drummer starts it or marks a loop in this moment, then nothing changes and the app says why.
  - key: n6p5
    text: Given the open song at a place in a loop, or with a loop that rests, when the library has taken a new version of it, then the new version stands at the same place, and the same bars repeat or rest.
  - key: jntj
    text: Given the open song with a loop, when the library has taken a new version that has these bars or this fill no longer, then the whole song repeats.
verification-method: test
derives-from:
  - { id: ff089f9e-f598-43fd-aab2-f40ed3240bdb, version: n2:12b5bd9644291c90, title: Have each new export on the iPhone }
---

The app must take files from its folder only while no song plays.
