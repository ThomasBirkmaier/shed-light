---
id: e59eece8-a531-45e5-9edc-4f9ef2fbd483
type: system-requirement
status: draft
title: Say why a file waits
rationale: The drummer sits at the drums without the computer and has to know whether an export is missing, late or useless.
requirement-type: functional
acceptance-criteria:
  - key: nhrq
    text: Given a file that the iPhone is still fetching, when the drummer looks at the list, then the reason is that it is on its way.
  - key: hxg7
    text: Given a MIDI file without a recording and a recording without a MIDI file, when the drummer looks at the list, then the reason for each is the file that is missing.
  - key: mxbd
    text: Given a file that the app could not read, when the drummer looks at the list, then the reason says so.
  - key: gg1n
    text: Given two recordings for the same part of a song, when the drummer looks at the list, then the one that does not count stands there as needless.
  - key: hxzx
    text: Given a deleted song whose files are still in the folder, when the drummer looks at the list, then the reason for each file is the deletion.
  - key: p90g
    text: Given a recording for a song that is older than the one that the song took, when the newer one is gone from the folder, then the reason is that the song had a newer one.
verification-method: test
derives-from:
  - { id: ff089f9e-f598-43fd-aab2-f40ed3240bdb, version: n2:12b5bd9644291c90, title: Have each new export on the iPhone }
---

The app must name each music file in its folder that no song uses, together with the reason.
