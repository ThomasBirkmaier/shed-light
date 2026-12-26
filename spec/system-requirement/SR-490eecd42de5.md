---
id: d78bed66-b4ae-4c49-8dc4-490eecd42de5
type: system-requirement
status: draft
title: Make the notes larger with a finger
rationale: A drummer with a stick in one hand has one finger for the iPhone.
requirement-type: functional
acceptance-criteria:
  - key: sbs6
    text: Given a whole song, when a finger moves up by 110 points on an upright iPhone, or by 75 points on one on its side, then the notes are 2.7 times larger, and the mark of the time keeps its place.
  - key: xz25
    text: Given a song, when a finger moves down again and again, then the whole song is in view; if more than 85 percent of it are in view when the finger leaves, then the notes glide to the whole song.
  - key: rn0r
    text: Given a finger that moved up or down by less than 40 points, when it goes on to the side, then the notes have their size from before, and the finger moves them.
  - key: tnhs
    text: Given a loop that stands still, when a finger makes the notes larger, then the place where the finger came down keeps its place on the stage.
  - key: m1x7
    text: Given notes that the drummer made larger, when the app opens a song again, then they have this size; if they were smaller than two fifths of the usual size, then they have the usual one.
  - key: qr1r
    text: Given two fingers on the notes, when their distance doubles, then the notes are twice as large, and the song does not start.
  - key: pw4c
    text: Given a song, when a finger moves down until the whole song is in view and back up before it leaves, then the notes show the same part of the song as before.
  - key: dv7k
    text: Given a loop that plays, when a finger made the notes smaller and leaves, then all bars of the loop are in view if they have room.
  - key: hs3n
    text: Given a finger that comes down on the line above the notes, when it moves down, then it changes the size of the notes and marks nothing.
  - key: c5mn
    text: Given fingers that change the size of the notes, when the system takes these fingers away, then the notes keep their new size and go on below the mark of the time.
  - key: r6vk
    text: Given a finger that marks more bars than the stage shows, when a second finger comes down, then the marked bars are gone, and the notes have their size from before.
verification-method: test
derives-from:
  - { id: d26c209b-833f-4c81-bbdd-19f2a7805a1a, version: n2:1fc955ca22737d87, title: Pick a stretch out of the whole song }
supersedes:
  - { id: 171693bc-4e14-4b96-b831-6f13896a493f, version: n2:f9fdaabb8ff065ed, title: Change the size of the bars }
---

A finger that moves up must make the notes larger, and one that moves down must show more of the song, up to the whole song. Two fingers must do the same. The place that plays must keep its place on the stage as long as the fingers move, or in a loop that stands still the place under the finger. A loop that plays and has room must come into view as a whole when the finger leaves. The app must keep the size, but not open a song with notes below two fifths of the usual size.
