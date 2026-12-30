---
id: 379defe8-905a-4b9b-b531-93bca4a1fda6
type: system-requirement
status: approved
title: List the songs of a playlist
rationale: The band plays the songs of a playlist in a fixed order. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: h91m
    text: Given a playlist, when the drummer gives it the third song, the first song, the third song again and an unknown song, then it has the third and the first song.
  - key: c25q
    text: Given a song in an album and in a playlist, when the drummer removes the song, then neither of them has it.
  - key: f3gb
    text: Given a playlist with three songs, when the drummer removes the playlist, then the library still has the three songs.
verification-method: test
derives-from:
  - { id: 37d1c313-dc33-4dc7-b95e-c2e6e1481db8, version: n2:dc85b30dd15e96c0, title: Keep the songs of albums and performances together }
status-version: n2:de499f35e3352839
---

The app must keep the songs of each playlist in the order that the drummer chose, each song at most once.
