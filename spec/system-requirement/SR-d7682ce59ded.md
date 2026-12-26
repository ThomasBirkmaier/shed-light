---
id: 42bfb3cd-18e9-4ea6-a17d-d7682ce59ded
type: system-requirement
status: draft
title: Play an added loop as it is
rationale: The drummer already chose where the loop starts and ends. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: n12p
    text: Given an added loop of bars 3 and 4 and a setting of 1 bar before and after a place, when the drummer practises the loop, then it plays bars 3 and 4.
verification-method: test
derives-from:
  - { id: 41c28f97-72c2-4cd4-9ad6-2fdfd46fd036, version: n2:0f67ad91a4cddbfa, title: Learn a hard place and play it in the song }
---

The app must play a loop that the drummer added without any bar before or after it.
