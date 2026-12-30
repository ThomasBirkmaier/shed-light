---
id: e9f8e71a-f93a-4868-9a6f-e8fa9a02d27c
type: system-requirement
status: approved
title: Change a level while a round plays
rationale: The drummer mutes the band to practise with drums and click, and brings it back without losing the beat. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: fqr7
    text: Given a round that repeats at half its tempo or at its own, when the app sets the level of one recording to 0, also right after a change of the place of the recording, then this recording is silent from 0.025 s on, also in the next pass, and the other one sounds as if nothing had changed.
  - key: q7m5
    text: Given a round in which both recordings are at level 0, when the app sets them to 1, then the next stroke of each starts within 1 ms of its beat, with at least 90 % of its level.
  - key: gry3
    text: Given two recordings of a steady tone, when the app moves their levels again and again, then no two samples in a row lie further apart than 1.5 times as far as in the tone itself.
  - key: v8zw
    text: Given a round with a click, when the app sets the level of the click to 0 and back to 1, then no click sounds in between and the next one starts within 0.1 ms of its beat.
verification-method: test
refines:
  - { id: 7f9f3110-bc46-46b9-8659-7edbe2fe1f60, version: n2:632905f8afbaa5e5, title: "Play a song with band, drums and click" }
supersedes:
  - { id: b2e4a686-a7c6-4883-aed0-04fa9affaf91, version: n2:e7edb55dad076796, title: Leave out the drums in a round }
  - { id: 48e58c0f-7109-4de0-93dd-9f42109e9aa5, version: n2:59a7e4b9fd205167, title: Switch the drums while a round plays }
status-version: n2:a2cf165a5b1ff5f3
---

When the app sets another level while a round plays, the audio core must reach it within 0.025 s and go on from the same place in the song.
