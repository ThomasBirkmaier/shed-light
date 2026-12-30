---
id: 6e82e313-334a-4ddb-9cdd-f07cb7eecbc7
type: system-requirement
status: approved
title: Show the usual drums in every song
rationale: "A drummer learns once where a sound stands and finds it there in every song. If a song had places only for its own drums, each song would look different, and the notes of a song with few drums would seem lost on the screen. What counts is the sound that comes next, so cymbals that sound alike share a place: with one for each cymbal of a large set, the notes would be too dense to read."
requirement-type: functional
acceptance-criteria:
  - key: ds0k
    text: Given a song that plays only the snare and the kick, when its notes are drawn, then the names crash, china, ride, hi-hat, three toms, snare and kick stand beside them from the top to the bottom, in every style.
  - key: tmgd
    text: Given a song that plays the floor tom, when its notes are drawn, then the floor tom has a place too, and other sounds, which the song does not play, have none.
  - key: fxn9
    text: Given two songs that play different ones of the usual drums, when they are drawn, large and in small, then the kick stands at the same height in both songs.
verification-method: test
derives-from:
  - { id: 037ab4b0-f1e0-4dc9-8c20-0a4c04d0b30f, version: n2:9d845e9ec90efab5, title: See at a glance what to play }
status-version: n2:84bfa79ba3b00b87
---

The notes and the small picture of the song must have the same places in every song: one each for the crashes, the china, the ride, the hi-hat, three toms, the snare and the kick, also if the song does not play them. Any other drum must have a place in the songs that play it, and in no other.
