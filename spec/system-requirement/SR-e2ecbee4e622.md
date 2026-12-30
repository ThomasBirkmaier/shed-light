---
id: d8a386fe-073e-4105-bc3f-e2ecbee4e622
type: system-requirement
status: approved
title: Follow with the next round
rationale: The app can then change the passage or the tempo from round to round without a break. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: jby9
    text: Given a round that repeats and a next round at another place in the song, which the app names 0.02 s before the end of the round or earlier, when the round ends, then the first click of the next round starts within 0.1 ms of the end.
  - key: cx4q
    text: Given a next round with half the rate, when it starts, then its clicks and the strokes of its recording follow each other at twice the distance.
  - key: f898
    text: Given a round that repeats, when the app names a next round 0.001 s before its end, then the round plays once more and the next round follows it.
  - key: xw02
    text: Given a round that repeats and a next round, when the app withdraws the next round before the end, then the round starts again.
  - key: cmb9
    text: Given a round that does not repeat and no next round, when the round ends, then the audio core reports the end and no further click sounds.
verification-method: test
refines:
  - { id: d12dbb72-d0ee-4ba0-8959-125b4668b12f, version: n2:073b44a1475adb3b, title: Repeat a passage without a break }
status-version: n2:948c77bec7f49080
---

When a round ends and the app has named a next round at least 0.02 s before, the audio core must start that round at once at its rate.
