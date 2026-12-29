---
id: ebaf9ba0-6eef-4831-83c5-07bb9cfa2c37
type: system-requirement
status: draft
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
verification-method: test
derives-from:
  - { id: 459713a8-ceee-463c-b242-bebab7caa96a, version: n2:a56a38a26f9dd31b, title: Operate the app between two rounds }
---

The app must let the drummer change the tempo at once with one finger, from one multiple of 5 beats per minute to the next and exactly to the original tempo. One touch must switch between the original tempo and the last slower one.
