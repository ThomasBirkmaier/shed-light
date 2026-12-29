#!/bin/bash
# Tests stale-suppressions.awk with the findings and the suppressions of made-up files.
set -euo pipefail

scripts="$(cd "$(dirname "$0")" && pwd)"
readonly scripts
folder="$(mktemp -d)"
readonly folder
trap 'rm -rf "${folder}"' EXIT
passed=0

# Compares what the script lists for these findings and suppressions with the last value.
# If it lists anything, it also has to fail.
expect() {
    local description="$1" expected="$4" expected_status=0 status=0 output
    printf '%s' "${2:+$2$'\n'}" > "${folder}/findings.txt"
    printf '%s\n' "$3" > "${folder}/suppressions.txt"
    [[ -z "${expected}" ]] || expected_status=1
    output="$(awk -f "${scripts}/stale-suppressions.awk" "${folder}/findings.txt" \
        "${folder}/suppressions.txt" 2>&1)" || status=$?
    if [[ "${status}" -ne "${expected_status}" || "${output}" != "${expected}" ]]; then
        printf 'FAILED: %s: exit code %s\n%s\n' "${description}" "${status}" "${output}" >&2
        exit 1
    fi
    passed=$((passed + 1))
    printf 'ok: %s\n' "${description}"
}

readonly FINDING='a.cpp:5:9: error: text [group-one,other-two]'
expect "a suppression on the line of its finding" "${FINDING}" \
    'a.cpp:5:  // NOLINT(group-one): reason' ''
expect "a pattern for a group of checks" "${FINDING}" \
    'a.cpp:5:  // NOLINT(group-*): reason' ''
expect "a suppression on the line above" "${FINDING}" \
    'a.cpp:4:  // NOLINTNEXTLINE(other-two): reason' ''
expect "a suppression of several lines" "${FINDING}" \
    $'a.cpp:4:  // NOLINTBEGIN(group-one): reason\na.cpp:6:  // NOLINTEND(group-one)' ''
expect "one check of two without a finding" "${FINDING}" \
    'a.cpp:5:  // NOLINT(group-one,group-three): reason' 'a.cpp:5: group-three suppresses nothing'
expect "a suppression in another file" "${FINDING}" \
    'b.cpp:5:  // NOLINT(group-one): reason' 'b.cpp:5: group-one suppresses nothing'
expect "a suppression while there is no finding at all" '' \
    'a.cpp:5:  // NOLINT(group-one): reason' 'a.cpp:5: group-one suppresses nothing'
expect "a suppression without a reason" "${FINDING}" \
    'a.cpp:5:  // NOLINT(group-one)' 'a.cpp:5: a suppression names its check and its reason'

readonly WARNING='a.cpp:5:9: error: text [clang-diagnostic-one]'
readonly PUSH='a.cpp:1:#pragma clang diagnostic push'
readonly IGNORED_ONE='a.cpp:2:#pragma clang diagnostic ignored "-Wone"'
readonly IGNORED_TWO='a.cpp:3:#pragma clang diagnostic ignored "-Wtwo"'
readonly INNER=$'a.cpp:3:#pragma clang diagnostic push\na.cpp:4:#pragma clang diagnostic pop'
readonly POP='a.cpp:6:#pragma clang diagnostic pop'
expect "a pragma around its finding" "${WARNING}" "${PUSH}"$'\n'"${IGNORED_ONE}"$'\n'"${POP}" ''
expect "the first of two pragmas without a finding" \
    'a.cpp:5:9: error: text [clang-diagnostic-two]' \
    "${PUSH}"$'\n'"${IGNORED_ONE}"$'\n'"${IGNORED_TWO}"$'\n'"${POP}" \
    'a.cpp:2: clang-diagnostic-one suppresses nothing'
expect "a pragma whose finding stands behind the pop of an inner push" "${WARNING}" \
    "${PUSH}"$'\n'"${IGNORED_ONE}"$'\n'"${INNER}"$'\n'"${POP}" ''
expect "a pragma that holds up to the end of the file" "${WARNING}" "${IGNORED_ONE}" \
    'a.cpp:2: a pragma that no pop ends'

printf 'All %s checks passed.\n' "${passed}"
