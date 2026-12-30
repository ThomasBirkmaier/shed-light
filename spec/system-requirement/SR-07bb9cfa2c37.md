---
id: ebaf9ba0-6eef-4831-83c5-07bb9cfa2c37
type: system-requirement
status: approved
title: Set the tempo with one finger
rationale: The drummer slows a place down and speeds it up again many times, with one hand and without a look.
requirement-type: functional
acceptance-criteria:
  - key: wqkb
    text: Given a tempo of 120, when a finger moves by one step, then the tempo is 125, and by one step to the other side of its start 115.
  - key: rjh5
    text: Given a finger that moved beyond the slowest or the fastest tempo, when it moves back to its start, then the tempo is the one from the start.
  - key: vztg
    text: Given a finger on the control of the tempo, when it first moves in another direction than the one that changes the tempo, then the tempo stays as it is for as long as this finger lies there.
  - key: m2q9
    text: Given a finger that rests on the control of the tempo, when the song comes to a place with another original tempo, then the ratio of the tempo to the original one stays; when the finger moves on, then the tempo changes from the one at this place.
  - key: nzjf
    text: Given a loop at 72 of originally 120 quarter notes per minute, when the drummer goes one step up or down, then it plays at 75 or 70.
  - key: kphp
    text: Given a loop at 120 of originally 128 quarter notes per minute, when the drummer goes up step by step, then it plays at 125, 128 and 135.
  - key: yzw5
    text: Given a new song at 160 quarter notes per minute, when the drummer changes between the original and the other tempo, then it plays at 130 and at 160, and after the drummer chose 100, at 160 and at 100.
verification-method: test
derives-from:
  - { id: 459713a8-ceee-463c-b242-bebab7caa96a, version: n2:790338ed093e6eaa, title: Operate the app between two rounds }
based-on:
  - { id: 6790f439-a915-498f-b70f-fba903919a8d, version: n2:36474933f2f51cd1, title: Tempos that the drummer can choose }
status-version: n2:9008f1e2a7b796ee
---

The app must let the drummer change the tempo at once with one finger, from one multiple of 5 beats per minute to the next and exactly to the original tempo. A multiple of 5 that is at most 2 beats per minute away from the original tempo must be left out. One touch must switch between the original tempo and the last other one, which is the multiple of 5 nearest to 80 percent of the original tempo until the drummer chooses one.
