---
id: 34848134-5958-4971-b23c-cd6c9e35d4e7
type: system-requirement
status: draft
title: Keep the tempo and the levels at the camera island
rationale: The notes need the whole display, and the drummer changes the tempo and the levels only between two rounds. Beside the island nothing else has room. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: t3jx
    text: Given an iPhone on its side, when the drummer taps beside the island, then the controls open, and with another tap they close; both happen at once if the drummer wants less motion.
  - key: g7kd
    text: Given closed controls, when a finger pulls them by a third of the way and leaves slowly, then they open, and otherwise close; when it swipes, then the direction decides, and beyond the end they give way only a little.
  - key: h2qe
    text: Given open controls, when the song plays and nobody touches them for 3 seconds, then they close; as long as the song stands still or the settings for the click are open, they stay.
  - key: w9vb
    text: Given a drummer who holds the practice screen on its side for the first time, when it appears, then the controls are open and close after 1.5 seconds, unless the drummer uses them.
  - key: c5fy
    text: Given a display of 956 by 440 points with the island on the left or on the right, when the controls open, then the shape grows from the island to 226 by 424 points at that side, no control lies below the island, and the number and the bars go from beside the island into the shape.
  - key: n4vb
    text: Given closed controls and the island on the left, when a finger taps the button to the library at the edge that lies nearest to the island, then the library opens, and the controls stay closed.
verification-method: test
derives-from:
  - { id: ae478937-8a50-4f30-9f43-3d9791101a2d, version: n2:663dbc239bbc818c, title: Practise with the iPhone upright or on its side }
---

On an iPhone on its side, the tempo and the levels must stand small beside the camera island as long as nobody needs them. A tap beside the island or a finger that pulls inwards must let a black shape with the large controls grow out of the island; another tap, a finger that pushes it back or a finger that leaves the notes must let it go back. The number and the bars must be the same all the way. On an iPhone without an island, the shape must come out of the edge of the display.
