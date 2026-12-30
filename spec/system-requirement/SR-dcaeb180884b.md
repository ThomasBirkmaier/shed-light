---
id: 854b4d86-924c-4dcb-b678-dcaeb180884b
type: system-requirement
status: approved
title: Repeat a round without a gap
rationale: A gap or a shift between two rounds takes the drummer out of the beat. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: bw2p
    text: Given a round of two bars at 133 beats per minute that repeats, when it plays 100 times, then every click of the last pass starts within 0.1 ms of the place that an uninterrupted click would have.
  - key: xn5w
    text: Given a recording with a stroke on the first tick of a round that repeats, which may be the very start of the recording, when the round plays at 0.3 to 1.25 times its tempo, then in each pass this stroke starts within 0.1 ms of the end of the pass before, with at least 90 % of its level.
  - key: p5s9
    text: Given a recording with a loud attack on the first tick of a round that repeats, when the round starts again, then the attack sounds with at least 90 % of its level in the recording.
  - key: t27y
    text: Given a recording of noise, when a round repeats at 0.6 times its tempo or at its own, then the 4 ms around the middle of the crossfade before each new pass are as loud as the sound before the crossfade, within 0.5 dB on average.
  - key: vfkn
    text: Given a recording of a steady tone and a round that holds whole periods of it, when the round repeats at its own tempo, then the tone goes on into the next pass as if there were no new pass, within 1 percent of its level.
  - key: dzv2
    text: Given a recording of a steady tone and a round that repeats, when the tempo changes or the recording moves within the 25 ms before a new pass, then no two samples in a row are further apart than twice as far as in the tone.
  - key: ypr0
    text: Given a recording with two short strokes 24 to 46 ms apart and a round that repeats and starts between them, 6 to 14 ms before the second one, when it plays at 0.75 or 1.2 times its tempo, then in each later pass the second stroke sounds within 1 ms of its place with at least 80 % of its level.
  - key: h93s
    text: Given a recording of a steady tone that starts 3 to 6 ms before a round that repeats, when the round plays at 0.9 times its tempo, then no two samples in a row are further apart than three times as far as in the tone.
verification-method: test
refines:
  - { id: d12dbb72-d0ee-4ba0-8959-125b4668b12f, version: n2:073b44a1475adb3b, title: Repeat a passage without a break }
status-version: n2:6477ff38bcba1f6c
---

When a round that repeats ends, the audio core must start it again at once, so that both passes follow each other as if they were one.
