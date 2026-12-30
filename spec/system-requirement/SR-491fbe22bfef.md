---
id: d121ca44-fe4e-4345-8b1d-491fbe22bfef
type: system-requirement
status: approved
title: Refuse unusable input
rationale: A damaged file then leads to a message instead of a crash. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: cpjb
    text: Given a song with a tempo of 0, a meter of 0/4, an unordered list of strokes, a stroke before its start or after its end, or a length above 24 hours, when the app loads it, then the audio core refuses it.
  - key: py8v
    text: Given a round without a passage, with a passage past the end of the song, with a passage below 0.05 s, with a rate of 0 or with 17 beats of count-in, when the app starts it, then the audio core refuses it.
  - key: gs6p
    text: Given a level of a part that is below 0, above 4 or no number, a gain beyond 24 dB in either direction, a level of a click above 1, a pitch below 100 Hz or above 8000 Hz, a rate below 0.25 or above 1.5, or a recording more than 24 hours away from the song, when the app sets it, then the audio core refuses it.
  - key: wxzp
    text: Given a round that plays, when the app hands over a song, a round or a setting that is refused, then the round sounds as without it.
  - key: q7w5
    text: Given no song is loaded, when the app starts a round, then the audio core refuses it for that reason.
  - key: r8cq
    text: Given 256 requests that the audio output has not taken yet, when the app sends another one, then the audio core refuses it and takes requests again after the next block.
verification-method: test
refines:
  - { id: 7f9f3110-bc46-46b9-8659-7edbe2fe1f60, version: n2:632905f8afbaa5e5, title: "Play a song with band, drums and click" }
status-version: n2:bf6fb81abea45118
---

The audio core must refuse a song, a round or a setting with a value outside its documented range and go on as before.
