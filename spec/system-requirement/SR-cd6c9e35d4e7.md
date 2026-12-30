---
id: 34848134-5958-4971-b23c-cd6c9e35d4e7
type: system-requirement
status: approved
title: Hide the tempo and the levels while the drummer plays
rationale: The notes need the whole display of an iPhone on its side, and the drummer changes the tempo and the levels only between two rounds. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: t3jx
    text: Given an iPhone on its side, when the drummer asks for the controls, then they appear, and they go when the drummer sends them away; both happen at once if the drummer wants less motion.
  - key: g7kd
    text: Given hidden controls, when a finger pulls them out by a small part of the way and leaves, then they hide again; when it goes far enough or moves fast, then they appear; beyond their end they follow the finger only a little.
  - key: h2qe
    text: Given controls that the drummer has brought out or used, when the song plays and nobody uses them for 3 seconds, then they hide; as long as the song stands still or the settings for the click are open, they do not hide by themselves.
  - key: w9vb
    text: Given a drummer who holds the practice screen on its side for the first time, when it appears, then the controls are in view and hide after 1.5 seconds, unless the drummer uses them.
  - key: c5fy
    text: Given an iPhone with the camera on the left or on the right, when the controls are hidden or in view, then the tempo and the levels are shown, and the camera covers none of them.
  - key: n4vb
    text: Given hidden controls, when a finger touches the way to the library next to them, then the library opens, and the controls stay hidden.
  - key: nzzg
    text: Given controls that are in view while the song stands still, when a finger moves the notes or the small picture of the song and leaves, then the controls hide.
verification-method: test
derives-from:
  - { id: ae478937-8a50-4f30-9f43-3d9791101a2d, version: n2:663dbc239bbc818c, title: Practise with the iPhone upright or on its side }
status-version: n2:ae3ee5ad0f99d54f
---

On an iPhone on its side, the tempo and the levels must take no room from the notes as long as nobody needs them, but show their present values. One touch must bring the controls out, and they must go by themselves when the drummer plays on.
