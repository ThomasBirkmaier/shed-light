---
id: 52a21b7c-e3c6-4e43-b973-e55d6fbe3d20
type: system-requirement
status: approved
title: Keep the songs on the iPhone
rationale: A drummer practices without a network and with the same songs over many days.
requirement-type: functional
acceptance-criteria:
  - key: kqnt
    text: Given a song that came into the library, when the app starts again, then the song is still there and opens with its tempo and the changes of the drummer.
  - key: wvhn
    text: Given a song in the library, when the drummer deletes it, then its files are gone from the iPhone.
  - key: y7ps
    text: Given a list of songs that the app cannot read, when the app starts, then it says so and does not replace the list.
  - key: kndm
    text: Given a new song that the app cannot save, when the import fails, then no files of the song stay in the app.
  - key: b2fb
    text: Given a song for which the drummer types a new title, when the drummer leaves the app before the title is confirmed and the app ends, then the song has the new title when the app starts again.
  - key: zw34
    text: Given a song with a picture, when the drummer deletes the song or takes its picture away and the app cannot save the list of the songs, then the song stays with its files and its picture.
  - key: mxsp
    text: Given a list of songs that the app could not read at its start, when the drummer wants to add songs or a playlist, or opens a file of another app with this one, then the app says again that it cannot read the list.
verification-method: test
derives-from:
  - { id: 37d1c313-dc33-4dc7-b95e-c2e6e1481db8, version: n2:dc85b30dd15e96c0, title: Keep the songs of albums and performances together }
based-on:
  - { id: c9cc5be1-9168-4317-b518-ab52736fd8cc, version: n2:00bc5a635ee9a701, title: Songs on a new iPhone }
status-version: n2:e6dbfdcfbec1b370
---

The app must keep each song with its files, its tempo and the changes of the drummer until the drummer deletes it.
