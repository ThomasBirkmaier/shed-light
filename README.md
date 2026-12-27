<!-- markdownlint-disable MD013 MD033 -- Only HTML gives a picture for light, dark, a narrow window and still. -->
<h1>
  <img src="site/icons/icon.svg" width="34" height="34" alt="" align="top">
  ShedLoop
</h1>

<p>
  <picture>
    <source media="(max-width: 600px) and (prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset="docs/readme/practice-narrow-dark-still.webp">
    <source media="(max-width: 600px) and (prefers-reduced-motion: reduce)" srcset="docs/readme/practice-narrow-light-still.webp">
    <source media="(max-width: 600px) and (prefers-color-scheme: dark)" srcset="docs/readme/practice-narrow-dark.webp">
    <source media="(max-width: 600px)" srcset="docs/readme/practice-narrow-light.webp">
    <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset="docs/readme/practice-wide-dark-still.webp">
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/readme/practice-wide-light-still.webp">
    <source media="(prefers-color-scheme: dark)" srcset="docs/readme/practice-wide-dark.webp">
    <img src="docs/readme/practice-wide-light.webp" width="100%" alt="The app plays a song. Each drum has a row, and a stick runs over the notes. A finger marks two bars with a fill, and they repeat. Then it drags the tempo from 112 to 80 BPM.">
  </picture>
</p>
<!-- markdownlint-enable MD013 MD033 -->

A practice app for drummers. It shows the drum part of your song as it plays,
repeats the bars you mark and slows them down. Free, for iPhone.

**[Homepage](https://thomasbirkmaier.github.io/shed-loop/)** &nbsp;·&nbsp;
[Privacy](https://thomasbirkmaier.github.io/shed-loop/privacy.html)
&nbsp;·&nbsp; [Add a song](docs/add-a-song.md) &nbsp;·&nbsp; [Help](#help)
&nbsp;·&nbsp; [Build it](#build-it) &nbsp;·&nbsp; [Look inside](#look-inside)
&nbsp;·&nbsp; [License](#license)

Not out yet: a closed test is running, the App Store comes next. For iOS 26 or
later.

## Loop the fill, then play the song

- **Play the song.** The notes show what your headphones play, over Bluetooth
  too.
- **Mark the fill.** Draw over its bars, with a run-up. They repeat without a
  gap.
- **Slow it down.** Drag the tempo while it plays. The pitch stays.
- **Mute the band.** Only the drums and the click are left.
- **Back into the song.** Loop the whole verse. Then let it go on.

Each of these is one touch, because the other hand holds the sticks.

## You see at once what to play

<!-- markdownlint-disable MD013 MD033 -- As above, a picture for light, dark and a narrow window. -->
<p>
  <picture>
    <source media="(max-width: 600px) and (prefers-color-scheme: dark)" srcset="docs/readme/styles-narrow-dark.webp">
    <source media="(max-width: 600px)" srcset="docs/readme/styles-narrow-light.webp">
    <source media="(prefers-color-scheme: dark)" srcset="docs/readme/styles-wide-dark.webp">
    <img src="docs/readme/styles-wide-light.webp" width="100%" alt="The same two bars in four styles. Blocks: each stroke is as long as the space to the next one. Hand path: a line follows the hands from drum to drum. Score: note heads, stems and beams. Grid: a field for each beat.">
  </picture>
</p>
<!-- markdownlint-enable MD013 MD033 -->

Every drum has its own row, the same one in every song, and only the drums have
a color.

## Your own songs

- **A song** is its recording and a MIDI file with the drums, as a program such
  as Logic Pro writes them. Put both into the folder ShedLoop in iCloud Drive,
  and [the song is in the app](docs/add-a-song.md).
- **The click** comes from the notes and follows every change of tempo and time.
- **Sections** come from the markers of the MIDI file, and the app points out
  the fills.
- **The drums** can have a recording of their own. Then you set their level too.

## It never grades you

No score, no streak: you hear yourself when a fill sits. No account, no ads, no
tracking, no server. Your songs stay on your iPhone and in your own iCloud.

## Help

The [support page](https://thomasbirkmaier.github.io/shed-loop/support.html)
answers the usual questions. Report a problem as an
[issue](https://github.com/ThomasBirkmaier/shed-loop/issues/new/choose), but a
security problem [in private](SECURITY.md).

## Build it

On a Mac with Xcode 27.2:

```sh
git clone https://github.com/ThomasBirkmaier/shed-loop.git
cd shed-loop
open ShedLoop.xcodeproj
```

Run the scheme `ShedLoop` in a simulator. `scripts/build-app.sh test build`
builds and tests the app as the checks do, and [CLAUDE.md](CLAUDE.md) lists
every other check. To change the app, [make your own version](CONTRIBUTING.md).

## Look inside

- **[Audio core](Packages/AudioEngine)**: C++ that plays the song, the drums and
  the click in time and stretches them. The compiler refuses every call in it
  that could make the sound wait.
- **[Practicing](Packages/PracticeCore)**: reads MIDI files and drum maps,
  divides songs and leads through practice.
- **[Notes](Packages/Notation)**: turns the drum part into pictures. Each style
  is held to approved ones.
- **[Requirements](spec)**: every rule from the need to its test, kept with
  [ReqSeq](https://github.com/ThomasBirkmaier/ReqSeq).
- **[Way to TestFlight](docs/testflight.md)**: how a change becomes a build.

## License

[Apache License 2.0](LICENSE): use it, change it, build on it. Only the name and
the icon are [not included](NOTICE), so an app made from this code needs its own.
The libraries in it keep [their own licenses](THIRD-PARTY.md).
