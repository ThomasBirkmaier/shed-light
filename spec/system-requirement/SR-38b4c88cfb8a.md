---
id: 8babb771-fe52-45f2-9932-38b4c88cfb8a
type: system-requirement
status: draft
title: Loop a section on the small picture
rationale: "The drummer taps what should repeat, without a small target to hit. Each surface with only one job cannot be misunderstood: a finger that rested or moved a little here made loops that nobody wanted. Single bars are easier to mark above the notes, where the drummer sees them large."
requirement-type: functional
acceptance-criteria:
  - key: h20f
    text: Given a song, when the drummer taps any bar, a fill or the name of a section, then this section repeats, and after another tap the whole song; the music goes on meanwhile.
  - key: m7vd
    text: Given a loop, when the drummer taps another section, or the section around the bars that repeat, then this section repeats instead.
  - key: q4xs
    text: Given a finger that rests on the small picture, that moves over an end of a loop, or that is the second one, when it leaves, then it marked no bars and moved no end; a tap beside the song does nothing.
verification-method: test
derives-from:
  - { id: d26c209b-833f-4c81-bbdd-19f2a7805a1a, version: n2:1fc955ca22737d87, title: Pick a stretch out of the whole song }
supersedes:
  - { id: 2e777976-ff9f-464e-910d-c95e26b856cc, version: n2:67b9e0abe289787b, title: Go to a bar in the overview }
  - { id: 5c95800d-4dfc-4ce8-8ce1-088988ec714d, version: n2:87a2484e490961b3, title: Loop the bars under a resting finger }
---

On the small picture of the song, a tap anywhere in a section must loop exactly this section, and a tap in the section that repeats must let go of it. The small picture must make no other loop and must not change one.
