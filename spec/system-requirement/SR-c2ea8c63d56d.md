---
id: c32e48a2-2742-4ace-a679-c2ea8c63d56d
type: system-requirement
status: obsolete
title: Return to the song before the place
rationale: The drummer tries the place in the song and needs a few bars to get into the groove. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: nqc4
    text: Given a loop of a fill in bar 16, when the drummer goes back to the whole song, then the song goes on at bar 12.
  - key: czs5
    text: Given a loop of a fill in bar 2, when the drummer goes back to the whole song, then the song goes on at bar 1.
verification-method: test
derives-from:
  - { id: 41c28f97-72c2-4cd4-9ad6-2fdfd46fd036, version: n2:0f67ad91a4cddbfa, title: Learn a hard place and play it in the song }
---

The app must continue the whole song 4 bars before the practised place when the drummer leaves its loop.
