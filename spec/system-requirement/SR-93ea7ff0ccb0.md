---
id: ab052d92-322d-4d7d-b31e-93ea7ff0ccb0
type: system-requirement
status: draft
title: Name each section after its marker
rationale: The parts of a song repeat, so a name alone does not tell which of them is meant. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: b0xn
    text: Given a song with the sections Verse, Chorus and Verse, when the app opens it, then the third one is the second Verse.
  - key: dpkg
    text: Given a bar with the markers Verse, one without a name, Quiet and Verse, when the app opens the song, then the section there has the name Verse / Quiet.
  - key: bnqz
    text: Given files whose markers are written in UTF-8, in UTF-16, in the old encoding of the Mac or in the one of Windows, when the app imports them, then the sections have the same names, with the same accented letters.
  - key: t27n
    text: Given a song with the sections Verse, Verse, Verse 2 and Chorus, when the app shows it, then they are named Verse 1, Verse 3, Verse 2 and Chorus.
verification-method: test
derives-from:
  - { id: 3c4100fc-0b90-48a7-950b-15b0b9aa92c6, version: n2:1b8796b88b792ead, title: Find the hard places of a song }
---

The app must name each section after its markers and number the sections with the same name.
