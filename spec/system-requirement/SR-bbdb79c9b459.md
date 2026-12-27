---
id: 93a13b40-9744-4d54-965a-bbdb79c9b459
type: system-requirement
status: draft
title: Keep the screen on
rationale: Nobody touches the iPhone during a long loop, so the system would turn the screen off.
requirement-type: functional
acceptance-criteria:
  - key: gkpc
    text: Given a song that plays, when nobody touches the iPhone for the time after which it locks itself, then the screen stays on.
  - key: hy7r
    text: Given a song that stands still and a drummer who has chosen nothing else, when nobody touches the iPhone for the time after which it locks itself, then the screen turns off.
verification-method: demonstration
derives-from:
  - { id: 459713a8-ceee-463c-b242-bebab7caa96a, version: n2:a56a38a26f9dd31b, title: Operate the app between two rounds }
---

The app must keep the screen on while a song or a count-in plays.
