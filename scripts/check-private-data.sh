#!/bin/bash
# Refuses private data, because everyone can read this repository and its pull requests,
# and both keep every version:
#
#   check-private-data.sh history    every commit: its files, its message and its author
#   check-private-data.sh text       the standard input, such as the text of a pull request
#
# private-data.awk says what counts as private.
set -euo pipefail
# The files can hold any bytes.
export LC_ALL=C

scripts="$(cd "$(dirname "$0")" && pwd)"
readonly scripts

if [[ $# -ne 1 || ("$1" != history && "$1" != text) ]]; then
    printf 'Usage: %s history|text\n' "$0" >&2
    exit 2
fi

if [[ "$1" == text ]]; then
    awk -v plain=1 -f "${scripts}/private-data.awk"
    exit
fi

is_shallow="$(git rev-parse --is-shallow-repository)"
if [[ "${is_shallow}" != false ]]; then
    echo "This copy of the repository lacks older commits. Fetch them with: git fetch --unshallow" >&2
    exit 2
fi

git -c core.quotePath=false log --all -m --format=fuller --raw --patch --unified=0 \
    --no-color --no-ext-diff --no-textconv |
    awk -f "${scripts}/private-data.awk"
