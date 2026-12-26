---
id: 8babb771-fe52-45f2-9932-38b4c88cfb8a
type: system-requirement
status: draft
title: Choose a place on the small picture
rationale: One touch leads to each place that the drummer sees, and the same touch leads back.
requirement-type: functional
acceptance-criteria:
  - key: r5rc
    text: Given a whole song, when the drummer taps a fill, or a place a few points before it, then the fill repeats; a tap right after the fill goes to that bar.
  - key: g48t
    text: Given the loop of a fill or marked bars, when the drummer taps the loop, then the whole song goes on.
  - key: p798
    text: Given the loop of a section with a fill, when the drummer taps the fill, then the fill repeats.
  - key: y9nd
    text: Given a loop, when the drummer taps a bar beside it, then the whole song goes on at the start of this bar.
  - key: p4fy
    text: Given a song, when the drummer taps the number of a fill, then the fill repeats, and after another tap the whole song.
  - key: h20f
    text: Given a song, when the drummer taps the name of a section, then the section repeats, and after another tap the whole song.
verification-method: test
derives-from:
  - { id: d26c209b-833f-4c81-bbdd-19f2a7805a1a, version: n2:1fc955ca22737d87, title: Pick a stretch out of the whole song }
supersedes:
  - { id: 2e777976-ff9f-464e-910d-c95e26b856cc, version: n2:67b9e0abe289787b, title: Go to a bar in the overview }
---

On the small picture of the song, a tap on a fill or on its number must loop the fill, a tap on the name of a section must loop the section, and the same tap again must let go. A tap on a loop must let go of it, and a tap on another bar must go there.
