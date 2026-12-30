---
id: ef983840-dd5e-4e51-9a1d-1b5f2de14ee0
type: system-requirement
status: approved
title: Click between two beats
rationale: At a slow tempo the gap between two beats is hard to divide by feeling. Half a beat lasts 0.33 s at 91 beats per minute. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: zgxc
    text: Given clicks between the beats always, when a song in 4/4 at 120 beats per minute plays, then a click with the pitch for clicks between beats starts 0.25 s after each beat.
  - key: ycz1
    text: Given clicks between the beats only at a slow tempo and a song at 120 beats per minute, when it plays at half its tempo, then a click starts 0.5 s after each beat.
  - key: s0tn
    text: Given clicks between the beats only at a slow tempo, when a song at 120 beats per minute plays at its tempo, then no click starts between two beats.
  - key: h926
    text: Given clicks between the beats switched off, when a song at 40 beats per minute plays, then no click starts between two beats.
  - key: tqds
    text: Given clicks between the beats only at a slow tempo, when half a beat lasts 0.3295 s or 0.3305 s, then no click or one click sounds between two beats.
verification-method: test
refines:
  - { id: 19c42fb2-baa9-47a6-bc33-9964202f82fd, version: n2:675fdf9496fec443, title: Practise a song at a slower tempo }
status-version: n2:ffe8cc1bf2542d5d
---

The audio core must sound a click halfway between two beats when the app has switched it on, either always or only while half a beat lasts at least 0.33 s.
