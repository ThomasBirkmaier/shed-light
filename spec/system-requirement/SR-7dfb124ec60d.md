---
id: 09837170-3178-441d-b9aa-7dfb124ec60d
type: system-requirement
status: approved
title: Set the level of each part
rationale: The drummer sets how much of the drums and the click stands out against the band. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: vht3
    text: Given one part at level 1 and the two others at level 0, when a round plays, then only that part sounds. This holds for each of the three parts.
  - key: tts6
    text: Given two levels for the recording of the band or for that of the drums, one half of the other, when it plays at each, then every sample at the lower level is half of that at the higher level, within 1 %.
verification-method: test
refines:
  - { id: 7f9f3110-bc46-46b9-8659-7edbe2fe1f60, version: n2:632905f8afbaa5e5, title: "Play a song with band, drums and click" }
status-version: n2:fc8ab40553c7a7b5
---

The audio core must play the recording of the band, that of the drums and the click each at the level that the app has set for it.
