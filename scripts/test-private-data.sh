#!/bin/bash
# Tests check-private-data.sh with a small repository for each case.
#
# The check also reads this file, so the examples of private data are put together here.
set -euo pipefail

scripts="$(cd "$(dirname "$0")" && pwd)"
readonly scripts
folder="$(mktemp -d)"
readonly folder
trap 'rm -rf "${folder}"' EXIT
readonly AT="@"
readonly ADDRESS="somebody${AT}mail.test"
readonly HOME_FOLDER="/Users""/somebody"
readonly TEAM="DEVELOPMENT_TEAM"
# The tests see neither the name nor the settings of whoever starts them.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL="test${AT}example.com"
export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL="test${AT}example.com"
passed=0

# Ends the tests with the output of the check.
fail() {
    printf 'FAILED: %s\n' "$1" >&2
    cat "${folder}/output.txt" >&2
    exit 1
}

# Starts a repository with one commit that holds nothing private.
start() {
    cd "${folder}"
    rm -rf repository
    git init --quiet repository
    cd repository
    commit_file notes.txt "Nothing private"
}

# Commits a file with the given text.
commit_file() {
    mkdir -p "$(dirname "$1")"
    printf '%s\n' "$2" > "$1"
    git add --all
    git commit --quiet --message "docs: add a file"
}

# Runs the check and compares its exit code and its output, which never repeats the finding.
expect() {
    local description="$1" expected_status="$2" expected_text="$3" status=0
    shift 3
    "${scripts}/check-private-data.sh" "$@" > "${folder}/output.txt" 2>&1 || status=$?
    [[ "${status}" -eq "${expected_status}" ]] || fail "${description}: exit code ${status}"
    if [[ -n "${expected_text}" ]]; then
        grep --quiet --fixed-strings -- "${expected_text}" "${folder}/output.txt" ||
            fail "${description}: the output lacks \"${expected_text}\""
    elif [[ -s "${folder}/output.txt" ]]; then
        fail "${description}: the output is not empty"
    fi
    if grep --quiet somebody "${folder}/output.txt"; then
        fail "${description}: the output repeats the finding"
    fi
    passed=$((passed + 1))
    printf 'ok: %s\n' "${description}"
}

# Expects that the check finds this in the history.
expect_found() {
    expect "$1" 1 "$2" history
}

nothing_private() {
    start
    commit_file a.txt "noreply${AT}anthropic.com 1+a${AT}users.noreply.github.com A${AT}Example.com"
    commit_file b.txt "/Users""/runner/work /Users""/Shared ~/Music uses: actions/checkout${AT}v7.0.1 a ${AT} b.test"
    commit_file c.xcconfig "${TEAM} ="
    commit_file Sources/MIDIFile.swift "let name = \"Song.mid\""
    commit_file d.txt "support${AT}github.com git${AT}github.com:a/b.git icon${AT}2x.png"
    commit_file Packages/A/third_party/b/b.h "Copyright ${ADDRESS}"
    commit_file "App/Demo/Shed Warm-Up.m4a" "sound"
    # This change stays on the computer.
    printf '%s\n' "${ADDRESS}" > notes.txt
    git stash --quiet
    expect "accepts a history without private data" 0 "" history
}

files_of_songs() {
    local name
    for name in "Song somebody.mp3" "Album/SONG somebody.WAV" somebody.m4b; do
        start
        commit_file "${name}" "sound"
        expect_found "refuses ${name##*.}" "an audio file"
    done
    start
    commit_file "Lied für somebody.mid" "notes"
    expect_found "refuses a MIDI file" "a MIDI file"
    start
    commit_file somebody.AD2Map "map"
    expect_found "refuses a drum map" "a drum map"
    start
    commit_file somebody.logicx/ProjectData "song"
    expect_found "refuses a project of Logic Pro" "a project of a music program"
}

renamed_file() {
    start
    commit_file somebody.bin "sound"
    git mv somebody.bin somebody.flac
    git commit --quiet --message "docs: rename a file"
    expect_found "refuses a file that gets the name of a song later" "an audio file"
}

removed_again() {
    start
    commit_file somebody.mid "notes"
    commit_file a.txt "Mail to ${ADDRESS}"
    git rm --quiet somebody.mid a.txt
    git commit --quiet --message "docs: remove the files"
    expect_found "refuses a file that is gone again" "a MIDI file"
    expect_found "refuses a line that is gone again" "a.txt: an e-mail address"
}

other_branch() {
    start
    git switch --quiet --create other
    commit_file a.txt "${HOME_FOLDER}/Music"
    git switch --quiet -
    expect_found "looks at every branch" "a.txt: the home folder of a Mac"
    expect_found "says how to get out" "git branch --all --contains"
}

merge() {
    start
    git switch --quiet --create other
    commit_file b.txt "Text"
    git switch --quiet -
    commit_file c.txt "Text"
    git merge --quiet --message "docs: merge" other
    printf '%s\n' "${ADDRESS}" > d.txt
    git add d.txt
    git commit --quiet --amend --no-edit
    expect_found "looks at what only a merge adds" "d.txt: an e-mail address"
}

lines_of_files() {
    start
    # Without a look at the state, these lines would pass for lines of git.
    commit_file a.txt "$(printf '++ b/other.txt\n%s' "${ADDRESS}")"
    expect_found "names the file of a line" "a.txt: an e-mail address"
    start
    commit_file a.pbxproj "${TEAM} = ABCDE12345;"
    expect_found "refuses the team of an Apple account" "the team of an Apple account"
    start
    commit_file a.pbxproj "\"${TEAM}[sdk=iphoneos*]\" = ABCDE12345;"
    expect_found "refuses the team for one kind of device" "the team of an Apple account"
    start
    commit_file Packages/A/third_party/b.h "${HOME_FOLDER}/b"
    expect_found "looks at the files of a library" "b.h: the home folder of a Mac"
    start
    printf 'a\0%s/Music\n' "${HOME_FOLDER}" > a.dat
    commit_file a.txt "Text"
    expect_found "looks into a file that is no text" "a.dat: the home folder of a Mac"
    start
    printf 'a\0\001 b %s c\n' "${ADDRESS}" > a.dat
    commit_file a.txt "Text"
    expect_found "finds an address in a file that is no text" "a.dat: an e-mail address"
    start
    printf 'a\0\001 b%sc.de c\n' "${AT}" > a.dat
    commit_file a.txt "Text"
    expect "accepts a few letters around a sign in a picture" 0 "" history
    start
    commit_file "${ADDRESS}.txt" "Text"
    expect_found "looks at the names of files" "name of a file: an e-mail address"
}

message_and_author() {
    start
    git commit --quiet --allow-empty --message "docs: change" --message "Ask ${ADDRESS}"
    # The change of another commit stands before the message.
    commit_file a.txt "Text"
    expect_found "refuses an address in a message" "author or message: an e-mail address"
    start
    GIT_AUTHOR_EMAIL="${ADDRESS}" git commit --quiet --allow-empty --message "docs: change"
    expect_found "refuses the address of an author" "author or message: an e-mail address"
    start
    GIT_COMMITTER_EMAIL="${ADDRESS}" git commit --quiet --allow-empty --message "docs: change"
    expect_found "refuses the address of a committer" "author or message: an e-mail address"
}

plain_text() {
    printf 'commit 1\n/Users''/runner/work\n' > "${folder}/text.txt"
    expect "accepts a text without private data" 0 "" text < "${folder}/text.txt"
    printf 'Title\n\nSee %s/Desktop\n' "${HOME_FOLDER}" > "${folder}/text.txt"
    expect "refuses private data in a text" 1 "line 3: the home folder of a Mac" text \
        < "${folder}/text.txt"
    printf 'noreply%santhropic.com, %s' "${AT}" "${ADDRESS}" > "${folder}/text.txt"
    expect "looks at each address of a line" 1 "line 1: an e-mail address" text \
        < "${folder}/text.txt"
}

wrong_use() {
    start
    expect "refuses an unknown word" 2 "Usage" files
    expect "refuses a missing word" 2 "Usage"
    git clone --quiet --depth 1 "file://${folder}/repository" "${folder}/shallow"
    cd "${folder}/shallow"
    expect "refuses a repository without its older commits" 2 "lacks older commits" history
}

# Each case makes its own repository, so the order does not matter; a random one proves it.
cases="$(printf '%s\n' files_of_songs lines_of_files merge message_and_author \
    nothing_private other_branch plain_text removed_again renamed_file wrong_use | sort -R)"
for case in ${cases}; do
    "${case}"
done
printf 'All %s checks passed.\n' "${passed}"
