---
id: 5633cc49-6430-4355-a6b6-acb96c902ca5
type: system-requirement
status: approved
title: Let the notes give way to the controls
rationale: A drummer who reads the notes while changing the tempo would lose the place if they jumped. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: m4cw
    text: Given eight bars that the drummer marked, or a whole song in view, when the controls appear and go, then all of these bars are in view all the time, and at the end the notes look as before.
  - key: z8tr
    text: Given a whole song, when the controls appear and go, then the size of the notes stays, the present place stays in view, and only the number of bars changes; notes that are on their way to another part of the song still arrive there.
  - key: rr7r
    text: Given controls that are in view, when the drummer opens the settings for the click, then the notes and the controls keep their places.
  - key: k2tw
    text: Given open settings for the click, when the drummer taps beside them or on their button again, then they close, and nothing else happens.
verification-method: test
derives-from:
  - { id: ae478937-8a50-4f30-9f43-3d9791101a2d, version: n2:663dbc239bbc818c, title: Practise with the iPhone upright or on its side }
status-version: n2:5e09eda4c55de640
---

While the controls appear or go, the notes and the small picture of the song must make room without a jump and stay readable all the time.
