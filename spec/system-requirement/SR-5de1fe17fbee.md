---
id: e2b485f8-3d06-4b91-ac0e-5de1fe17fbee
type: system-requirement
status: approved
title: Know the artist of each song and album
rationale: Most songs of an album have the artist of the album, so the drummer sets it once. A song of someone else on the same album must still be found under its own artist. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: t649
    text: Given an album of one artist with a song of its own and one of another artist, and a single of the second artist, when the drummer looks for each of them, then the first one has the album and no other song, and the second one has no album and both songs.
  - key: dnjt
    text: Given an album without an artist whose songs all name the same one, when the drummer looks for this artist, then the album is there; if one of its songs names another artist or none, then the album has none, and each of the other songs is there under its artist.
  - key: sndg
    text: Given an artist name with spaces around it, one in other upper and lower case, and one of spaces alone, when the drummer gives them to songs, then the first two are the same artist without these spaces, and the third is none.
  - key: hz9n
    text: Given an album with an artist and a song of another artist, or an album whose songs all name the same artist, when the drummer gives the album a new artist, then all of its songs have the new one, except for the song of another artist.
  - key: czrb
    text: Given an album with an artist and a song without its own, when the drummer makes the song a single, moves it to an album of another artist or removes the album, then the song still has its artist.
  - key: zwys
    text: Given a library with an artist of an album and one of a song, when the app stores and reads it, then it is the same, and a library that was stored without artists still has its songs and no artist.
verification-method: test
derives-from:
  - { id: 69012fb7-7c8e-4197-9f34-46de00234f8f, version: n2:1aaa36b5f096b2ca, title: Find the songs of one artist }
status-version: n2:bd7db7921d82bd4f
---

The app must know an artist for each song and album that has one. A song has its own artist or else that of its album, and an album has its own or else the one that all of its songs name.
