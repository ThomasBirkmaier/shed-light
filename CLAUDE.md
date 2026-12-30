# Working in this repository

ShedLight is an iPhone practice app for drummers. The rules below are the
project's own and come first; the practices in `reqseq-practices/` add to them.

## Before you act

Use the skill `following-practices` before you write or change code, a
requirement or a task, commit, propose a change, or add a dependency. It leads
you to the rules for exactly that act.

## Rules of the project

- Everything in the repository is in English: code, comments, texts, commit
  messages and pull requests. One language keeps every text searchable and
  readable for every contributor.
- Every compiler runs at its highest warning level and every linter with its
  strictest rules, and each warning fails the check. This holds for the
  project's own code, not for libraries, because only the project's own code can
  be fixed here.
- Exceptions from a compiler or linter rule are made one by one, each with its
  reason next to it. A wider exception hides the next real finding.
- The app shows a message for an error it can recover from and keeps running.
  This takes the place of the exit code in the practice "No abort on a
  recoverable error", because nothing reads the exit code of an iPhone app and
  its user would take the end of the app for a crash.
- No song, audio file or MIDI file of someone else enters the repository. It is
  public, and its history keeps every file.
- Nothing private enters a commit, a pull request or the log of a check: no
  personal address, no folder or team of a real account, and no title, note or
  measured value of a song that is not public. Everyone can read all three at
  once, and a later change does not take it back. So run
  `scripts/check-private-data.sh history` before each push. It finds files and
  addresses, but it cannot know a title.

## Practices written here

The packages `license-compliance`, `realtime-audio` and `undefined-behavior` in
`reqseq-practices/packages/` are the project's own. All other packages come from
<https://thomasbirkmaier.github.io/ReqSeq-practices/>. An update of those
replaces the folder, so keep the three packages and their lines in
`reqseq-practices/reqseq-workspace.yaml`.

## Requirements

The requirements of the app stand in the ReqSeq workspace `spec/`. Use the skill
`managing-requirements` to read or change them. If nobody gave the reason for a
requirement, write the likely one in its rationale and say there that it is
assumed.

## App

- `App/` holds the user interface, `AppTests/` the tests of what lies behind it,
  `AppUITests/` the tests that use it, and `Configuration/` every build setting.
  The project file sets none of its own, so a setting has one place and can carry
  its reason.
- `App/AppIcon.icon` is the icon of the app. Icon Composer opens it, and Xcode makes
  every look of iOS from it. `Mark.imageset` shows the same drawing without its
  ground, and `site/icons` shows it flat, so change all three together.
- `scripts/build-app.sh` builds the app for the checks and for TestFlight. It
  fails on every warning, also on those that no build setting turns into an error.
- `Packages/` holds everything that needs no iPhone, one Swift package for each
  subject. No package knows another one; the app joins them. So each of them is
  built and tested on Linux, in the image that `checks.yml` names.
- `Packages/PracticeCore` reads MIDI files and drum maps, divides songs, leads
  through practice and keeps the library. It plays and draws nothing.
- `Packages/AudioEngine` is the audio core: C++ in `Sources/AudioCore` that plays
  the song, and a thin Swift interface around it in `Sources/AudioEngine`. It
  knows no device, so all of its tests render to memory on Linux. The app only
  calls `AudioEngine`.
- `App/Library/Folder` follows the folder in iCloud Drive: `FolderKeeper` takes
  each look into the folder, `FolderIntake` brings the files into the library.
  Only `CloudWatch` and `CloudFolder` know iCloud, so the tests use a plain folder.
- `Packages/SongFolder` finds out which files belong to which song, by their names
  and by what the library took before. It reads no file: the app tells it what
  the folder in iCloud Drive holds and does what it plans.
- `third_party/` in a package holds unchanged copies of libraries. Each of them
  stands in `THIRD-PARTY.md` with its version and license, and the app shows the
  licenses.
- Everything that the audio callback reaches carries `SHEDLIGHT_REALTIME`. Clang
  then refuses each call in it that can wait or allocate.
- `Packages/Notation` turns the notes of a song into pictures. A picture test
  compares them with an approved SVG file. After a wanted change, run the tests
  with `RECORD_PICTURES=1` and look at every changed picture before the commit.
- A test names the acceptance criterion that it checks in its comment, such as
  `[SR-344672/AK-fsr6]`, because a Swift function name cannot hold the brackets.
  In the packages, the name of the test holds it.

## Product page

- `site/` is exactly what visitors get: plain files without a build. The workflow
  `site.yml` puts them online when somebody starts it, never by a merge, because
  the page tells of the app that people can get.
- The phone on the page is a drawing on a canvas, with the places and sizes of
  `App/`. Its notes in `site/data/song.json` are the marks that `Packages/Notation`
  draws of the demo song. After a visible change of the app, bring both up to date.
  The program that writes the file is not in this repository, but among the files
  of the Claude project, in `produktseite/quellen/zeichnen`.
- The types of the code stand in its comments. `site-tests/` checks what the page
  does, most of it without a browser.
- The page, the README and their pictures show only the demo song and made-up
  names.

## Commits and pull requests

`commitlint` checks every commit message and the title of every pull request, in
the form `fix: keep the click on the grid`. A pull request is squashed: its
title becomes the first line on `main`, its commit messages become the text
below. So the reason for a new dependency belongs in the commit message, not
only in the description of the pull request.

The first lines on `main` are also the list of changes in each release, below a
short text in plain words. `docs/release.md` says how to write that text and how
to publish a version. Never set a tag to try something: tags stay forever.

## Checks

The workflow `.github/workflows/checks.yml` runs all checks and names the
version and the hash of every tool. To run them before a commit:

- `npm ci`, then `npm run lint:commits` and `npm run lint:markdown`
- `npm run lint:site` and `npm run test:site`; the tests open the page in the
  Chromium that `npx playwright-core install --only-shell chromium` brings, or in
  the browser that `CHROME` names
- `yamllint --strict .` and `zizmor --persona=auditor .`, installed from
  `tools/requirements.txt`
- `actionlint` with `SHELLCHECK_OPTS="--enable=all --severity=style"`
- `scripts/test-package.sh <package>`, in the image of the job "Package" and with
  its SwiftLint
- `shellcheck --enable=all --severity=style scripts/*.sh`
- `scripts/test-release-text.sh`
- `scripts/test-stale-suppressions.sh`, after a change of `scripts/stale-suppressions.awk`
- `scripts/test-audio-core.sh` with each of `lint`, `gcc`, `address`, `thread`,
  `realtime` and `memory`, in the image that the workflow names, after
  `scripts/install-cpp-tools.sh`
- `reqseq workspace check --workspace reqseq-practices --fail-on warning`, and
  the same for `spec`
- `gitleaks git .` and `gitleaks dir .`; the workflow scans more paths than the
  default configuration
- `scripts/check-private-data.sh history`, and `scripts/test-private-data.sh` after
  a change of it
- `osv-scanner scan source --recursive .`

These need a Mac with the Xcode version that the workflow names:

- `swiftlint lint --strict` and
  `xcrun swift-format lint --strict --recursive App AppTests AppUITests Packages`;
  `.swift-format` turns on every rule
- `scripts/build-app.sh test build/test`
- `scripts/build-app.sh analyze build/analyze`
- `scripts/build-app.sh archive build/archive 1`
