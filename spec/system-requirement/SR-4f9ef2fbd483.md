---
id: e59eece8-a531-45e5-9edc-4f9ef2fbd483
type: system-requirement
status: approved
title: Say why a file waits
rationale: The drummer sits at the drums without the computer and has to know whether an export is missing, late or useless.
requirement-type: functional
acceptance-criteria:
  - key: nhrq
    text: Given new files of a song, one of which the iPhone is still fetching, when the drummer looks at the list, then the reason for each of them is that they are on their way, also if the only new file is a new version of one that the song has.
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
  - key: x6p7
    text: Given that the app could not store what it took from its folder, such as on a full iPhone, when the drummer looks at the list, then the app says why, and no more after it could store it.
verification-method: test
derives-from:
  - { id: ff089f9e-f598-43fd-aab2-f40ed3240bdb, version: n2:12b5bd9644291c90, title: Have each new export on the iPhone }
status-version: n2:65e0317ea3b5dbaa
---

The app must name each music file in its folder that no song uses, and each new drum map that it could not take, together with the reason. If it could not store what it took from the folder, it must say why.
