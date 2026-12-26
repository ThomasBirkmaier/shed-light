---
id: 42bfb3cd-18e9-4ea6-a17d-d7682ce59ded
type: system-requirement
status: draft
title: Repeat the marked bars as they are
rationale: The drummer already chose where the loop starts and ends, and comes back to it after a look at the rest of the song. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: n12p
    text: Given the marked bars 3 and 4 and a setting of 1 bar before and after a fill, when they repeat, then bars 3 and 4 play.
  - key: rpyj
    text: Given the marked bars 3 and 4 and a whole song that repeats since then, when the drummer chooses the marked bars, then bars 3 and 4 repeat.
  - key: nd3z
    text: Given a song of 24 bars, when the drummer marks bars 23 to 30, or only bars behind the end, then bars 23 and 24 repeat, or nothing changes.
  - key: hzmd
    text: Given a bar that is counted from 4 bars of a single quarter note and marked ordinary bars behind it, when the drummer starts a section within this bar, then the same strokes repeat as before.
  - key: ddcv
    text: Given a marked bar that is counted from bars of a single quarter note, when the drummer starts a section so that these are counted anew, then the bars repeat that now hold its strokes.
  - key: vqkq
    text: Given the marked bars 3 and 4, when the drummer chooses a fill and then the marked bars, then the fill still repeats, because no bars are marked any more.
verification-method: test
derives-from:
  - { id: 41c28f97-72c2-4cd4-9ad6-2fdfd46fd036, version: n2:da10b534f5dac459, title: Learn a hard place and play it in the song }
supersedes:
  - { id: 546add91-b54f-4022-b207-f15a4f8e2ed2, version: n2:34f55884254a0e35, title: Practise a place within its phrase }
  - { id: 2c4777ea-15ee-4c63-8d46-28e2b63e6175, version: n2:75f5fee43e803827, title: Propose the changes between sections }
---

The app must repeat exactly the bars that the drummer marked, and keep them while the song is open until the drummer marks others, goes some bars on or back, or chooses a fill.
