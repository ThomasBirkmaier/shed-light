---
id: 03d8e1ea-bb44-406b-8dc3-bb2e5cbe8c63
type: decision
status: approved
title: Bars before the MIDI file
rationale: The file tells nothing about the part that it leaves out. Audio formats add up to about a tenth of a second of silence, and an extra bar for it would only be a wait. A longer part than 5 minutes is not the start of the song. Assumed.
status-version: n2:237cf6547e84f2e9
---

Which bars does a song get for the part of the recording before its MIDI file? Assumed until decided: as many whole bars as cover this part, with the first tempo and the first ordinary time signature of the file. A rest of up to 0.15 seconds before a bar line gets no bar, and neither does a part of more than 5 minutes.
