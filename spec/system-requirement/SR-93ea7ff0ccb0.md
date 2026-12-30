---
id: ab052d92-322d-4d7d-b31e-93ea7ff0ccb0
type: system-requirement
status: approved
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
  - key: pv2w
    text: Given a song whose first marker, Verse, is at bar 3, when the app shows its sections, then they are named Part 1 and Verse.
  - key: ryt1
    text: "Given a marker with the text Marker ##, which a music program writes for a marker that nobody named, when the app imports the file, then this marker has no name."
verification-method: test
derives-from:
  - { id: 3c4100fc-0b90-48a7-950b-15b0b9aa92c6, version: n2:1b8796b88b792ead, title: Find the hard places of a song }
status-version: n2:c89c23a8a384969d
---

The app must name each section after its markers, or after its place among the sections if no marker names it, and number the sections with the same name.
