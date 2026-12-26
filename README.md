# ShedLoop

ShedLoop is an iPhone practice app for drummers, currently in the design phase.
It is meant to play a song together with its MIDI drum part, loop fills and
sections on the bar grid, and slow the song down without losing sync.

## Build

The app needs iOS 26 and is built with Xcode 27.2:

1. Open `ShedLoop.xcodeproj`.
2. Choose the scheme ShedLoop and a simulator, then run it.

`scripts/build-app.sh test build` builds and tests the app in the simulator, as
the checks do. `CLAUDE.md` lists every other check.
