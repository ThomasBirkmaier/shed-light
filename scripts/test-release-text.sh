#!/bin/bash
# Tests write-release-text.sh in small repositories that last only for the test.
set -euo pipefail

scripts="$(cd "$(dirname "$0")" && pwd)"
readonly scripts
folder="$(mktemp -d)"
readonly folder
trap 'rm -rf "${folder}"' EXIT
passed=0
status=0
home=""

# The settings of the person who runs the test must not reach the repositories.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.com
export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.com

# Checks that a command succeeds, and counts it.
check() {
    local description="$1"
    shift
    if ! "$@"; then
        printf 'FAILED: %s\n' "${description}" >&2
        cat "${home}/output.txt" >&2
        exit 1
    fi
    passed=$((passed + 1))
    printf 'ok: %s\n' "${description}"
}

# Creates an empty repository for one case and enters it.
prepare() {
    home="${folder}/$1"
    mkdir -p "${home}/repository/Configuration" "${home}/repository/docs/releases"
    cd "${home}/repository"
    git init --quiet --initial-branch=main
}

# Commits everything, with the given first line.
commit() {
    git add --all
    git commit --quiet --allow-empty --message "$1" --message "The reason, which the list leaves out."
}

# Sets the version of the app.
set_version() {
    printf '// Settings.\nMARKETING_VERSION = %s\nCURRENT_PROJECT_VERSION = 1\n' "$1" \
        > Configuration/Shared.xcconfig
}

# Writes the text of a commit, and keeps the result and the output of the script.
run() {
    status=0
    rm -rf "${home}/release"
    "${scripts}/write-release-text.sh" "$1" "${home}/release" > "${home}/output.txt" 2>&1 || status=$?
}

# Succeeds if a file of the release holds exactly the text from the standard input.
release_has() {
    diff "${home}/release/$1" - >> "${home}/output.txt"
}

# Succeeds if the script stopped with the given message and wrote nothing.
refused() {
    [[ "${status}" -eq 1 && ! -e "${home}/release" ]] &&
        grep --quiet --fixed-strings -- "::error::$1" "${home}/output.txt"
}

echo "The first version"
prepare first
set_version 1.0.0
commit "docs: say what the app is for"
commit "feat: play a song (#1)"
printf '**Practice your songs.**\n\n- **Loops.** Repeat a fill.\n' > docs/releases/1.0.0.md
commit "fix(sound)!: keep the click on the grid (#2)"
commit "feature branches are no kind of change"
run HEAD
head="$(git rev-parse HEAD)"
check "the script succeeds" test "${status}" -eq 0
check "the short text comes first, then every change" release_has text.md << 'TEXT'
**Practice your songs.**

- **Loops.** Repeat a fill.

<details><summary>All changes</summary>

### New

- feat: play a song (#1)

### Fixed

- fix(sound)!: keep the click on the grid (#2)

### Other changes

- feature branches are no kind of change
- docs: say what the app is for

</details>
TEXT
check "the title names the app and the version" release_has title <<< "ShedLight 1.0.0"
check "the tag names the version" release_has tag <<< "v1.0.0"
check "the commit has its full name" release_has commit <<< "${head}"

echo "The next version"
git tag v1.0.0
commit "feat: slow the band (#3)"
git tag another-tag
git tag v1.1.0-test
run HEAD
check "a version that is out is refused" refused "Version 1.0.0 is out already"
set_version 1.1
echo "**Slow it down.**" > docs/releases/1.1.md
# shellcheck disable=SC2016  # The backticks stand in the text; they run nothing.
commit 'build(deps): bump @types/node for <details> and `Set<@Sendable () -> Void>` (#4)'
commit 'test: compare a single ` with <b> (#5)'
build="$(git rev-parse HEAD)"
echo "**Slow the band down.**" > docs/releases/1.1.md
set_version 1.2
commit "docs: improve the short text (#6)"
run "${build}"
check "the script succeeds for an older commit" test "${status}" -eq 0
check "the list ends at the commit, and nothing in it acts as code" release_has text.md << 'TEXT'
**Slow the band down.**

<details><summary>All changes since v1.0.0</summary>

### New

- feat: slow the band (#3)

### Other changes

- test: compare a single ` with &lt;b> (#5)
- build(deps): bump @&#8203;types/node for &lt;details> and `Set<@Sendable () -> Void>` (#4)

[Compare v1.0.0 with v1.1](https://github.com/ThomasBirkmaier/shed-light/compare/v1.0.0...v1.1)

</details>
TEXT
check "the tag belongs to the version of the commit" release_has tag <<< "v1.1"
git tag v1.1 "${build}"
run "${build}"
check "a tag on the same commit is no obstacle" test "${status}" -eq 0

echo "What the script refuses"
run HEAD
check "a version without a short text" refused "Version 1.2 has no short text."
touch docs/releases/1.2.md
run HEAD
check "an empty short text" refused "Version 1.2 has no short text."
run missing
check "a commit that is not there" refused "The repository has no commit missing."
run --all
check "an option in the place of the commit" refused "The repository has no commit --all."
set_version "1.2 beta"
commit "build: break the version"
run HEAD
check "a version of another form" refused "Configuration/Shared.xcconfig has to name one MARKETING_VERSION"
printf 'MARKETING_VERSION = 1.2\nMARKETING_VERSION = 1.3\n' > Configuration/Shared.xcconfig
commit "build: name two versions"
run HEAD
check "two versions" refused "Configuration/Shared.xcconfig has to name one MARKETING_VERSION"
git rm --quiet Configuration/Shared.xcconfig
commit "build: lose the settings"
run HEAD
check "a commit without the settings" refused "The commit has no file Configuration/Shared.xcconfig."
git clone --quiet --depth 1 "file://${folder}/first/repository" "${home}/shallow"
cd "${home}/shallow"
run HEAD
check "a history that is cut off" refused "The history is cut off"
status=0
"${scripts}/write-release-text.sh" HEAD > "${home}/output.txt" 2>&1 || status=$?
check "a call without a folder" refused "Usage: scripts/write-release-text.sh <commit> <folder>"

printf '%s checks passed.\n' "${passed}"
