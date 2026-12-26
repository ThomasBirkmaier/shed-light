---
id: 7574bba0-5252-47ee-b344-bf3b742d11dd
type: system-requirement
status: obsolete
title: Show how much of a round has played
rationale: A drummer who waits for the next round sees when it starts. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: rcmk
    text: Given a loop of two bars, when its second bar starts, then half of the ring is full.
  - key: t39c
    text: Given a section whose loop leaves out a long rest, when the rest has passed, then the ring shows the share of the bars that play.
verification-method: test
derives-from:
  - { id: 037ab4b0-f1e0-4dc9-8c20-0a4c04d0b30f, version: n2:9d845e9ec90efab5, title: See at a glance what to play }
---

A ring around the button that starts the song must fill once in each round, and once in the whole song.
