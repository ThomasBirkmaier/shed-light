---
id: b2e4a686-a7c6-4883-aed0-04fa9affaf91
type: system-requirement
status: obsolete
title: Leave out the drums in a round
rationale: The drummer then plays the part alone with the band. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: zvk4
    text: Given a round without drums, when it plays, then no drum hit sounds.
  - key: wsf8
    text: Given a round with drums and a next round without drums, when the next round starts, then hits sound up to its start and none after it.
verification-method: test
refines:
  - { id: 7f9f3110-bc46-46b9-8659-7edbe2fe1f60, version: n2:632905f8afbaa5e5, title: "Play a song with band, drums and click" }
---

The audio core must leave out the drum hits in a round that the app has set to play without drums.
