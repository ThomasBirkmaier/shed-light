---
id: 9ecc74b4-5af2-4bdd-a4dd-6ec4fe7e4e84
type: system-requirement
status: approved
title: Keep an imported song when its files come into the folder
rationale: The drummer has loops in the imported songs and would otherwise find each of them twice. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: hpfg
    text: Given an imported song without an album, when files with its name come in the folder of an album, then the song gets these files, keeps its loops and stands in this album.
  - key: wr7n
    text: Given an imported song in another album, when files with its name come in the folder of an album, then the library gets a second song.
  - key: tj7t
    text: Given an imported song in an album, when files with its name come at the top of the folder and their recording does not name this album, then the library gets a second song.
  - key: cz9g
    text: Given an imported song in an album, when files with its name come at the top of the folder and their recording names this album, then the song gets these files and keeps its loops.
  - key: fjr5
    text: Given a new song in the folder that waits for the end of a playing song, when the drummer imports the same files by hand before it comes in, then the library has this song once, with the files of the folder.
  - key: w6wp
    text: Given two imported songs with the same name in the same album, when files with this name come into the folder and fit both, then the library gets a new song of them, and the two imported songs stay as they are.
  - key: q47c
    text: Given two imported songs with the same name that stand in no album, when files with this name come into the folder and fit both, then the library gets a new song of them, and the two imported songs stay as they are.
verification-method: test
derives-from:
  - { id: ff089f9e-f598-43fd-aab2-f40ed3240bdb, version: n2:12b5bd9644291c90, title: Have each new export on the iPhone }
status-version: n2:78a44c6bc02b1490
---

The app must take the files of a new song in its folder for a song that the drummer imported before, if exactly one imported song with the same name stands in the same album. If none does, the only imported song with this name that stands in no album must get the files.
