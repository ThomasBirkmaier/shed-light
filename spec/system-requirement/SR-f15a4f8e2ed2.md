---
id: 546add91-b54f-4022-b207-f15a4f8e2ed2
type: system-requirement
status: obsolete
title: Practise a place within its phrase
rationale: Most songs repeat after 4 bars, and a drummer leaves the groove only for the end of such a phrase. Assumed.
requirement-type: functional
acceptance-criteria:
  - key: z756
    text: Given a section from bar 1 to 8 and one from bar 9 on, when the drummer practises bar 4, 6, 7, 8, 9 or 11 within its phrase, then the loop plays bars 1 to 6, 1 to 8, 5 to 9, 5 to 10, 7 to 11, or 9 to 13.
verification-method: test
derives-from:
  - { id: 41c28f97-72c2-4cd4-9ad6-2fdfd46fd036, version: n2:0f67ad91a4cddbfa, title: Learn a hard place and play it in the song }
---

The app must offer a loop of a place with the phrase of 4 bars around it, at least 2 bars before it and 2 bars after it.
