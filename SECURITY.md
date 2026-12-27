# Security policy

## Supported versions

Security fixes go into the latest version of the app and into the branch `main`
only. Update the app before you report.

## Report a vulnerability

Do not open an issue for a security problem, because everyone could read it
before the fix is out.

Report it in private: choose "Report a vulnerability" on the
[security page](https://github.com/ThomasBirkmaier/shed-light/security) of this
repository, or open the
[form](https://github.com/ThomasBirkmaier/shed-light/security/advisories/new)
directly. Say what you found, how to see it, and which versions of ShedLight and
iOS you use. When the fix is out, the advisory is published with it.

## What matters most

ShedLight reads files that others can have made. So these reports help most:

- An audio file, a MIDI file or a drum map makes the app run code, crash or show
  other files.
- The app reads or changes files outside its library and its folder in iCloud
  Drive.
- Someone without write access can change this repository, its builds or what
  they upload to TestFlight.
