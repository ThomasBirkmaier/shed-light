---
id: 8babb771-fe52-45f2-9932-38b4c88cfb8a
type: system-requirement
status: approved
title: Repeat a section with one touch
rationale: "The drummer touches what should repeat, without a small target to hit. Each surface with only one job cannot be misunderstood: a finger that rested or moved a little here made loops that nobody wanted. Single bars are easier to mark in the notes, where the drummer sees them large."
requirement-type: functional
acceptance-criteria:
  - key: h20f
    text: Given a song without marked bars, when the drummer touches any place of a section in the small picture, then this section repeats, and after another touch the whole song; the music goes on meanwhile.
  - key: m7vd
    text: Given a loop, when the drummer touches another section, or the section around the bars that repeat, then this section repeats instead.
  - key: q4xs
    text: Given a finger that stays on the small picture for more than 0.6 seconds, that moves over it, or that is the second one, when it leaves, then it changed no loop; a touch beside the song does nothing.
  - key: w8gt
    text: Given a finger that comes down in a section of the small picture, when it is there, then the picture shows the section that it means, and shows none as soon as the finger would not choose it any more.
verification-method: test
derives-from:
  - { id: d26c209b-833f-4c81-bbdd-19f2a7805a1a, version: n2:1fc955ca22737d87, title: Pick a stretch out of the whole song }
supersedes:
  - { id: 2e777976-ff9f-464e-910d-c95e26b856cc, version: n2:67b9e0abe289787b, title: Go to a bar in the overview }
  - { id: 5c95800d-4dfc-4ce8-8ce1-088988ec714d, version: n2:87a2484e490961b3, title: Loop the bars under a resting finger }
status-version: n2:125cee7db21cad5e
---

In the small picture of the song, a touch anywhere in a section must repeat exactly this section, and a touch in the section that repeats must release it. The picture must show meanwhile which section the finger means. It must make no other loop and must not change one.
