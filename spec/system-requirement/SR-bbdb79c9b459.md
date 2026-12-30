---
id: 93a13b40-9744-4d54-965a-bbdb79c9b459
type: system-requirement
status: approved
title: Keep the screen on
rationale: Nobody touches the iPhone during a long loop, so the system would turn the screen off.
requirement-type: functional
acceptance-criteria:
  - key: gkpc
    text: Given a song that plays, also while the app counts in, when nobody touches the iPhone, then the app keeps it from locking itself.
  - key: hy7r
    text: Given a song that stands still and a drummer who has chosen nothing else, when nobody touches the iPhone, then the app lets it lock itself.
verification-method: test
derives-from:
  - { id: 459713a8-ceee-463c-b242-bebab7caa96a, version: n2:790338ed093e6eaa, title: Operate the app between two rounds }
status-version: n2:23e12fff3288e453
---

The app must keep the iPhone from locking itself while a song or a count-in plays.
