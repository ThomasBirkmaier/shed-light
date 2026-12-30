---
id: 42154009-6931-4af4-9b1f-9083cbafbc2e
type: system-requirement
status: approved
title: Take a cover from the drummer
rationale: Recordings from a music program mostly hold no cover, or the wrong one. The cover of an album holds for its songs, so the drummer sets it once, and a song that came out on its own can still have another one. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: cm0y
    text: Given an album of two songs, when the drummer gives the album a picture and one of the songs another one, then the album and the other song show the first picture, and this song shows its own.
  - key: qzn9
    text: Given an album and a song with a picture of the drummer, when new recordings with another picture or the name of a new album come in, or the last song of another album joins the album, then both keep theirs.
  - key: sfb0
    text: Given an album with a picture of the drummer, when the drummer takes it away, then the album has the cover that it had before.
  - key: jw0y
    text: Given a library with pictures of the drummer, when the app stores and reads it, then it has the same pictures, and a library that was stored without any still has its songs.
  - key: pq85
    text: Given a picture of the drummer, when the drummer replaces it or removes its album or its song, then the app no longer keeps its file.
  - key: phpv
    text: Given a wide photo and one that the camera took on its side, when the drummer chooses them, then each cover shows the upright middle of its photo as a square.
  - key: d5tr
    text: Given a file that is not a picture, when the drummer chooses it as a cover, then the app tells so, and the cover stays.
  - key: cyvr
    text: Given a picture that is still loading, when the drummer chooses another one, takes the picture away or deletes the album meanwhile, then the late picture changes nothing.
verification-method: test
derives-from:
  - { id: aa283b1c-9fb8-4186-8ded-4b62306c5e44, version: n2:a55f3d80b6845f79, title: Know an album by its cover }
status-version: n2:9a17c8abefd1d3f4
---

The drummer must be able to give an album or a song a picture as its cover, and to take it away again. The picture of a song must count more than that of its album, and both more than a picture in a recording. Only the drummer may change such a picture.
