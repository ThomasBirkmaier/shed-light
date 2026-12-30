---
id: d78bed66-b4ae-4c49-8dc4-490eecd42de5
type: system-requirement
status: approved
title: Choose how much of the song is in view
rationale: A drummer with a stick in one hand has one finger for the iPhone.
requirement-type: functional
acceptance-criteria:
  - key: sbs6
    text: Given a whole song, when one finger makes the notes larger, then the present place stays where it is on the screen.
  - key: xz25
    text: Given a song, when the drummer makes the notes as large or as small as possible, then one bar or the whole song is in view; if more than 85 percent of the song is in view when the finger leaves, then the notes go on to the whole song.
  - key: rn0r
    text: Given a finger that changed the size only a little, when it goes on to move the notes, then they have their size from before.
  - key: tnhs
    text: Given a loop that stands still, when a finger makes the notes larger, then the place where the finger came down stays where it is on the screen.
  - key: m1x7
    text: Given notes in a size that the drummer chose, when the app opens a song again, then they have this size, or the usual one if they would be smaller than 40 percent of it.
  - key: qr1r
    text: Given two fingers on the notes, when their distance doubles, then the notes are twice as large, and the song does not start.
  - key: pw4c
    text: Given a song, when the drummer makes the notes smaller up to the whole song and larger again in the same movement, then the notes show the same part of the song as before.
  - key: dv7k
    text: Given a loop that plays, when a finger made the notes smaller and leaves, then all bars of the loop are in view if they have room.
  - key: hs3n
    text: Given a finger that comes down where the drummer marks bars, when it changes the size of the notes, then it marks nothing.
  - key: c5mn
    text: Given fingers that change the size of the notes, when the system takes these fingers away, then the notes keep their new size and go on below the mark of the time.
  - key: r6vk
    text: Given a finger that marks more bars than the stage shows, when a second finger comes down, then the marked bars are gone, and the notes have their size from before.
  - key: yn7r
    text: Given two fingers that change the size of the notes, when a third one comes down and one of the first two leaves, then the notes keep their size until the distance of the other two changes.
verification-method: test
derives-from:
  - { id: d26c209b-833f-4c81-bbdd-19f2a7805a1a, version: n2:1fc955ca22737d87, title: Pick a stretch out of the whole song }
supersedes:
  - { id: 171693bc-4e14-4b96-b831-6f13896a493f, version: n2:f9fdaabb8ff065ed, title: Change the size of the bars }
status-version: n2:09988da26ee36742
---

The app must let the drummer choose with one finger, or with two, how much of the song the notes show, from about one bar to the whole song. The place that the drummer looks at must stay where it is meanwhile. The app must keep the choice, but open a song in the usual size if the notes would be smaller than 40 percent of it.
