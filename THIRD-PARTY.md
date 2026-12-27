# Third-party components

Everything in ShedLight that others made, with its license. A new component gets
its line here in the same change. Its license has to permit both ways in which
ShedLight is distributed: as a free app in the App Store and as source code in
this public repository. It also has to permit sale, because the
[license of ShedLight](LICENSE) lets everyone sell what they build from the code.

| Component | Version | License | Where |
| --- | --- | --- | --- |
| [Signalsmith Stretch] | 1.4.0, commit `a670068d9aeb` | MIT | `Packages/AudioEngine/third_party/signalsmith-stretch` |
| [Signalsmith Linear] | 0.6.4, commit `de55e6a50ffc` | MIT | `Packages/AudioEngine/third_party/signalsmith-stretch/signalsmith-linear` |

The MIT license asks for its text and the copyright in every copy. In the
repository, both stand next to the source code. For the app,
`ThirdPartyComponent.all` in the package `AudioEngine` holds them, and a test
compares the two.

The files are unchanged copies. Of both projects, only the headers that the app
needs are here.

## Not distributed

The tests load Catch2 (Boost Software License 1.0) when they run, and the
checks load the tools that `.github/workflows/checks.yml` names. None of this is
in the app or in the repository.

[Signalsmith Stretch]: https://github.com/Signalsmith-Audio/signalsmith-stretch
[Signalsmith Linear]: https://github.com/Signalsmith-Audio/linear
