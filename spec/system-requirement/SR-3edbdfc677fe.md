---
id: d85c4fe8-ae69-4ed2-ad11-3edbdfc677fe
type: system-requirement
status: approved
title: Practise with VoiceOver
rationale: A drummer who does not see the screen could otherwise not practise with the app at all. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: sdnc
    text: Given an iPhone with VoiceOver and an open song, when somebody does not look at the screen, then this person can start and stop the song, change the tempo and the level of the click, repeat a section, go on to the next one and return to the library.
  - key: d7w5
    text: Given a song without marked bars that stands in a section, when a drummer who uses VoiceOver repeats a section in the small picture of the song, then the section that VoiceOver names repeats, and with the same action after that the whole song plays again.
verification-method: demonstration
derives-from:
  - { id: 459713a8-ceee-463c-b242-bebab7caa96a, version: n2:790338ed093e6eaa, title: Operate the app between two rounds }
based-on:
  - { id: 97973920-bf45-4b2d-9af2-df11b0ea281f, version: n2:5c7b82f57a9fe25a, title: Marking bars with VoiceOver }
status-version: n2:342e5a031f6257bd
---

The app must let a drummer who uses VoiceOver start and stop a song, change its tempo and its levels, repeat a section, go from section to section and return to the library.
