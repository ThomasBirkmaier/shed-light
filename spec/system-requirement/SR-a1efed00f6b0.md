---
id: e64ec972-9f3b-42c4-b9f8-a1efed00f6b0
type: system-requirement
status: approved
title: Match the picture with the sound
rationale: A receiver behind the iPhone delays the sound without telling the system.
requirement-type: functional
acceptance-criteria:
  - key: b97h
    text: Given a steady click, when some taps follow their clicks by 400 milliseconds and then eight taps by 180 milliseconds, then the delay is 180 milliseconds.
  - key: x3hp
    text: Given a steady click, when seven taps follow their clicks by 150 milliseconds and one by 400 milliseconds, then the delay is 150 milliseconds.
  - key: zdjy
    text: Given a steady click, when three taps follow, then the delay is still the one from before.
  - key: t0hy
    text: Given a steady click, when all taps come 50 milliseconds before their clicks, then the delay is minus 50 milliseconds.
  - key: hzgh
    text: Given a measurement with three taps, when the sound breaks off and five more taps follow, then only these five count.
  - key: xcc5
    text: Given a measurement that runs, when another device with a delay of 40 milliseconds takes the sound, then the delay is 40 milliseconds until the drummer has tapped again.
  - key: w34t
    text: Given a song whose sound is not ready or whose notes the drummer has moved, when the drummer starts the measurement, then the click sounds, and the delay is right even if the click has the tempo of another song.
  - key: ssrq
    text: Given a song whose tempo changes within its first beat, or after the first or the second one, when the drummer starts the measurement, then all clicks follow each other at the same distance, and the delay is right.
  - key: jzgs
    text: Given a click that the drummer has muted or turned down to nothing, when the drummer starts the measurement, then the click sounds, and the band and the drums do not.
  - key: wwrv
    text: Given a measurement that has just started, when the system refuses the app its sound, then the app tells so, and the measurement waits for another start.
  - key: kdfx
    text: Given a steady click, when four taps follow their clicks by 183 milliseconds, then the delay is 180 milliseconds.
  - key: zxfg
    text: Given a song that plays, when the drummer starts the measurement, then the song stops.
  - key: fq2q
    text: Given a measurement that runs, when the drummer starts the song, then the measurement ends, and the song plays.
verification-method: test
derives-from:
  - { id: 465ff21b-18dd-4203-96b0-7f269d4065c5, version: n2:2013631c139a6fba, title: See what sounds }
status-version: n2:602de5906d297663
---

The app must measure how much later than the system knows the sound arrives, from taps of the drummer to a steady click. From the fourth tap on, it takes the mean of the last taps, eight at most, without the earliest and the latest one, and rounds it to 10 milliseconds. If the sound breaks off or another device takes it, the measurement starts anew. The click of the measurement and a song must never sound together: the one that starts stops the other.
