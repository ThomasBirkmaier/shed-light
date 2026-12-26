---
id: 42bfb3cd-18e9-4ea6-a17d-d7682ce59ded
type: system-requirement
status: draft
title: Repeat the marked bars as they are
rationale: The drummer already chose where the loop starts and ends, and comes back to it after a look at the rest of the song.
requirement-type: functional
acceptance-criteria:
  - key: n12p
    text: Given the marked bars 3 and 4, when they repeat, then bars 3 and 4 play.
  - key: rpyj
    text: Given the marked bars 3 and 4, when a section repeats or the whole song plays, then bars 3 and 4 are still marked.
  - key: nd3z
    text: Given a song of 24 bars, when the drummer marks bars 23 to 30, or only bars behind the end, then bars 23 and 24 repeat, or nothing changes.
  - key: hzmd
    text: Given a bar that is counted from 4 bars of a single quarter note and marked ordinary bars behind it, when the drummer starts a section within this bar, then the same strokes repeat as before.
  - key: ddcv
    text: Given a marked bar that is counted from bars of a single quarter note, when the drummer starts a section so that these are counted anew, then the bars repeat that now hold its strokes.
  - key: psqy
    text: Given the marked bars 3 and 4 that the drummer released, when the drummer moves the last bar to bar 6, then bars 3 to 6 repeat.
verification-method: test
derives-from:
  - { id: 41c28f97-72c2-4cd4-9ad6-2fdfd46fd036, version: n2:da10b534f5dac459, title: Learn a hard place and play it in the song }
supersedes:
  - { id: 546add91-b54f-4022-b207-f15a4f8e2ed2, version: n2:34f55884254a0e35, title: Practise a place within its phrase }
  - { id: 2c4777ea-15ee-4c63-8d46-28e2b63e6175, version: n2:75f5fee43e803827, title: Propose the changes between sections }
  - { id: 303869d4-e0b6-400c-b3fa-3a27bc6b413e, version: n2:7a47cf74e93fe980, title: Play bars before and after a fill }
---

The app must repeat exactly the bars that the drummer marked, and keep them until the drummer marks others or goes some bars on or back.
