# Release

Each version of the app gets a release on GitHub. Its text has two parts:

1. What is new, in a few plain words. They stand in
   `docs/releases/<version>.md`, such as `docs/releases/1.0.0.md`.
2. Every change since the version before, folded below them. The list comes from
   the first lines of the commits on `main`: new, fixed, other changes.

`scripts/write-release-text.sh` joins the two, and the workflow
`.github/workflows/release.yml` publishes the result.

## Write the short text

The text tells a drummer what the app can do now that it could not do before.
The first version has nothing before it, so its text says what the app is for.

- One bold sentence with the theme of the version comes first.
- Three to five points follow. Each has a bold keyword and one or two sentences
  on what the drummer can do now.
- The words are those of the app, not those of the commits. The text names no
  numbers of pull requests and no small fixes.
- What the drummer has to do after the update is always a point.
- Each point stays on one line, because GitHub shows every line break.

To pick the points, read the list of all changes. This writes the whole text into
the folder `build/release` and publishes nothing:

```sh
scripts/write-release-text.sh HEAD build/release
```

The script reads the version from the commit, so commit a new
`MARKETING_VERSION` first. The file of the short text has to be there as well, but
a single word is enough for the start.

## Publish a version

A tag and its release stay forever: nobody can move the tag, and its number is
used up. So the release on GitHub comes last, when people can already get the
version.

1. Add the short text in a pull request. If `MARKETING_VERSION` in
   `Configuration/Shared.xcconfig` names another version, change it there too.
2. After the merge, take the build from TestFlight to the App Store.
3. As soon as Apple has approved the version, raise `MARKETING_VERSION` to the
   next one. App Store Connect takes no more builds of an approved version, so
   without this no later change of the app reaches TestFlight.
4. Start the workflow
   [Release](https://github.com/ThomasBirkmaier/shed-light/actions/workflows/release.yml)
   on `main`, with the commit of the build that people get. The
   [TestFlight run](https://github.com/ThomasBirkmaier/shed-light/actions/workflows/testflight.yml)
   with the number of the build names it. The page of the new run shows the text.
5. If the text is right, start the workflow again with the same commit, and choose
   to publish.

If a workflow has changed since the commit, GitHub does not let the run create the
tag. The run in step 4 then warns and names the command that sets the tag by hand.
Run it only when text and commit are right, and then go on with step 5.

The short text comes from the newest commit on `main`, so it can still change after
the build. The title and the text of a published release can change as well: change
the file, then the release on GitHub.
