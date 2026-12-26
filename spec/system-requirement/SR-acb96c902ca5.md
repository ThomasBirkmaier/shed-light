---
id: 5633cc49-6430-4355-a6b6-acb96c902ca5
type: system-requirement
status: draft
title: Let the notes give way to the controls
rationale: A drummer who reads the notes while changing the tempo would lose the place if they jumped. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: m4cw
    text: Given a loop of eight bars, when the controls open and close, then all bars of the loop are in view all the time, and at the end the notes look as before.
  - key: z8tr
    text: Given a whole song, when the controls open and close, then the size of the notes stays, the place that plays stays below the mark of the time, only the number of bars changes, and a glide to another part of the song goes on.
  - key: rr7r
    text: Given controls that are in view, when the drummer opens the settings for the click, then the notes and the controls keep their places.
  - key: k2tw
    text: Given open settings for the click, when the drummer taps beside them or on their button again, then they close, and nothing else happens.
verification-method: test
derives-from:
  - { id: ae478937-8a50-4f30-9f43-3d9791101a2d, version: n2:663dbc239bbc818c, title: Practise with the iPhone upright or on its side }
---

While the controls at the camera island open or close, the notes and the song below them must get narrower or wider in step with them, and no image of the notes may disappear meanwhile.
