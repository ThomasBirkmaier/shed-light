#!/bin/bash
# Writes the text of a release: what is new in plain words, and below it every
# change from the commit messages.
#
# scripts/write-release-text.sh <commit> <folder>
#
# The commit is the one that the released app was built from; it names the version
# in Configuration/Shared.xcconfig. The plain words come from the file
# docs/releases/<version>.md as it is now, so they can still improve after the
# build. The folder receives the files commit, tag, title and text.md.
set -euo pipefail

readonly REPOSITORY="https://github.com/ThomasBirkmaier/shed-light"
readonly SETTINGS="Configuration/Shared.xcconfig"
readonly VERSION_FORM='^[0-9]+(\.[0-9]+){1,2}$'
readonly KIND_FORM='^(feat|fix)(\([^)]*\))?!?: '

# Ends the script with a message.
fail() {
    printf '::error::%s\n' "$1" >&2
    exit 1
}

# Prints a heading and the changes below it, or nothing if there are none.
print_changes() {
    local heading="$1"
    shift
    [[ $# -gt 0 ]] || return 0
    printf '### %s\n\n' "${heading}"
    printf -- '- %s\n' "$@"
    printf '\n'
}

[[ $# -eq 2 ]] || fail "Usage: scripts/write-release-text.sh <commit> <folder>"
root="$(git rev-parse --show-toplevel)"

commit="$(git rev-parse --verify --quiet --end-of-options "$1^{commit}")" ||
    fail "The repository has no commit $1."
shallow="$(git rev-parse --is-shallow-repository)"
[[ "${shallow}" == false ]] || fail "The history is cut off, so the list of changes would have gaps."

settings="$(git show "${commit}:${SETTINGS}")" || fail "The commit has no file ${SETTINGS}."
version="$(sed -n 's/^MARKETING_VERSION = //p' <<< "${settings}")"
[[ "${version}" =~ ${VERSION_FORM} ]] ||
    fail "${SETTINGS} has to name one MARKETING_VERSION such as 1.0.0, not \"${version}\"."

summary="docs/releases/${version}.md"
[[ -s "${root}/${summary}" ]] || fail "Version ${version} has no short text. docs/release.md says how to write ${summary}."

# A tag stays where it is forever, so a version that has one is out.
tag="v${version}"
if tagged="$(git rev-parse --verify --quiet "refs/tags/${tag}^{commit}")" && [[ "${tagged}" != "${commit}" ]]; then
    fail "Version ${version} is out already, with the commit ${tagged}. Raise MARKETING_VERSION in ${SETTINGS}."
fi

# The version before this one. The first version has none, and a tag such as
# v1.0.0-test is no version.
if previous="$(git describe --tags --abbrev=0 --match 'v[0-9]*' --exclude '*-*' "${commit}^" 2> /dev/null)"; then
    range="${previous}..${commit}"
    scope="All changes since ${previous}"
else
    previous=""
    range="${commit}"
    scope="All changes"
fi

# A name such as @types/node would notify a person of that name, so a space
# without a width follows the "@", and a "<" would start an HTML tag. Code between
# backticks does neither and stays as it is.
subjects="$(git log --first-parent --format=%s "${range}" | awk -F '`' -v OFS='`' '
    {
        in_pairs = NF % 2
        for (part = 1; part <= NF; part += in_pairs + 1) {
            gsub(/</, "\\&lt;", $part)
            gsub(/@/, "@\\&#8203;", $part)
        }
        print
    }
')"

features=()
fixes=()
others=()
while IFS= read -r subject; do
    if [[ ! "${subject}" =~ ${KIND_FORM} ]]; then
        others+=("${subject}")
    elif [[ "${BASH_REMATCH[1]}" == feat ]]; then
        features+=("${subject}")
    else
        fixes+=("${subject}")
    fi
done <<< "${subjects}"

mkdir -p "$2"
printf '%s\n' "${commit}" > "$2/commit"
printf '%s\n' "${tag}" > "$2/tag"
printf 'ShedLight %s\n' "${version}" > "$2/title"
{
    cat "${root}/${summary}"
    printf '\n<details><summary>%s</summary>\n\n' "${scope}"
    print_changes "New" ${features[@]+"${features[@]}"}
    print_changes "Fixed" ${fixes[@]+"${fixes[@]}"}
    print_changes "Other changes" ${others[@]+"${others[@]}"}
    if [[ -n "${previous}" ]]; then
        printf '[Compare %s with %s](%s/compare/%s...%s)\n\n' \
            "${previous}" "${tag}" "${REPOSITORY}" "${previous}" "${tag}"
    fi
    printf '</details>\n'
} > "$2/text.md"
