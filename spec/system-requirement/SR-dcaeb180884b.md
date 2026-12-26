---
id: 854b4d86-924c-4dcb-b678-dcaeb180884b
type: system-requirement
status: draft
title: Repeat a round without a gap
rationale: A gap or a shift between two rounds takes the drummer out of the beat. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: bw2p
    text: Given a round of two bars at 133 beats per minute that repeats, when it plays 100 times, then every click of the last pass starts within 0.1 ms of the place that an uninterrupted click would have.
  - key: xn5w
    text: Given a recording with a stroke on the first tick of a round that repeats, which may be the very start of the recording, when the round plays at 0.4 to 1.25 times its tempo, then in each pass this stroke starts within 0.1 ms of the end of the pass before, with at least 90 % of its level.
  - key: p5s9
    text: Given a recording with a loud attack on the first tick of a round that repeats, when the round starts again, then the attack sounds with at least 90 % of its level in the recording.
verification-method: test
refines:
  - { id: d12dbb72-d0ee-4ba0-8959-125b4668b12f, version: n2:073b44a1475adb3b, title: Repeat a passage without a break }
---

When a round that repeats ends, the audio core must start it again at once, so that both passes follow each other as if they were one.
