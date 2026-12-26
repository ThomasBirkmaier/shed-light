---
id: ebaf9ba0-6eef-4831-83c5-07bb9cfa2c37
type: system-requirement
status: draft
title: Set the tempo with one finger
rationale: The drummer slows a place down and speeds it up again many times, with one hand and without a look.
requirement-type: functional
acceptance-criteria:
  - key: wqkb
    text: Given a tempo of 120 and a finger on it, when the finger moves 12 points to the right on a short bar, then the tempo is 125, and 12 points to the left of its start 115.
  - key: rjh5
    text: Given a finger that moved beyond the slowest or the fastest tempo, when it moves back to its start, then the tempo is the one from the start.
  - key: vztg
    text: Given a finger on the tempo, when it first moves up or down, then the tempo stays as it is for as long as this finger lies there.
verification-method: test
derives-from:
  - { id: 459713a8-ceee-463c-b242-bebab7caa96a, version: n2:a56a38a26f9dd31b, title: Operate the app between two rounds }
---

A finger that moves on the tempo must change it at once, from one multiple of 5 beats per minute to the next and to the original tempo, as far as the bar below it is long for this change, but at least 12 points for each step. A tap must switch between the original tempo and the last slower one.
