---
id: b94cc7a2-16c7-44a9-a78e-ef4e0aebde7b
type: system-requirement
status: obsolete
title: Let the notes run on request
rationale: "Some drummers follow music that moves past a line more easily than a line that moves over the music. Whoever plays a loop hears no gap at its end, so the eye must not see one either. The place of the line is assumed: what comes matters more than what was."
requirement-type: functional
acceptance-criteria:
  - key: yvk3
    text: Given a song that runs, when any of its times plays, then this time stands at the place of the line.
  - key: vzww
    text: Given a song that runs, when it is laid out, then each of its bars stands once and without a gap beside the one before it, and a loop of one bar has the same scale as the whole song.
  - key: p8yb
    text: Given a loop that runs, when its last beat plays, then the first bar of the loop follows its end; when the song does not repeat, nothing follows.
  - key: fnvk
    text: Given a loop of one bar that runs, when it plays, then the stage shows it as often as it has room.
  - key: q7c3
    text: Given a fill whose last hit leads to a hit in the next bar, when both bars run, then the line of the hands joins the two hits.
  - key: dyx7
    text: Given notes that run, when a finger touches a hit in the next round, then the app takes the time of this hit.
  - key: b5q2
    text: Given a drummer who chose notes that run, when the app starts again, then the notes still run.
  - key: qqry
    text: Given the first round of a loop that runs, when it starts, then nothing stands before the loop; in the second round, the end of the loop stands there.
  - key: zqfn
    text: Given a section whose loop leaves out a long rest, when it runs, then the bar after the rest follows the bar before it without a gap.
  - key: ms86
    text: Given a loop that starts and ends within a longer fill, when it runs, then the stage shows no part of the bars beside the loop.
  - key: s6n4
    text: Given notes that run, when a finger rests on a bar, keeps still and leaves, then this bar plays in a loop, however far the notes have run.
  - key: kn6r
    text: Given a loop that runs, when another loop follows it without a stop, then nothing stands before the new loop in its first round.
verification-method: test
derives-from:
  - { id: 037ab4b0-f1e0-4dc9-8c20-0a4c04d0b30f, version: n2:9d845e9ec90efab5, title: See at a glance what to play }
---

On request, the note view must move the notes from the right to the left while the song plays, so that the time that is heard always stands at the same place, a little more than a fifth of the way across the notes. All bars must have the same scale, the end of a loop must lead into its next round without a gap, and the app must keep the choice.
