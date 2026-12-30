#!/bin/bash
# Lints, builds and tests one local package, and fails on every warning.
#
# scripts/test-package.sh <name of the folder in Packages>
#
# It needs the Swift toolchain and SwiftLint in the versions of the job "Package".
set -euo pipefail

cd "$(dirname "$0")/.."

[[ $# -eq 1 && -f "Packages/$1/Package.swift" ]] || {
    echo "Usage: scripts/test-package.sh <name of the folder in Packages>" >&2
    exit 2
}
package="Packages/$1"

# A new folder makes the compiler read every file. SwiftLint would skip each file
# that the log does not name.
folder="$(mktemp -d)"
trap 'rm -rf "${folder}"' EXIT
log="${folder}/build.log"

swiftlint lint --strict --quiet "${package}"
swift format lint --strict --recursive "${package}"

# With --verbose, the package manager writes its call for the manifest as a warning.
readonly MANIFEST_CALL="^warning: '[^']+': [^ ]+/swift-frontend "

# The log names every call of the compiler, which SwiftLint needs below. The
# settings that turn warnings into errors do not reach the package manager.
swift build --build-tests --verbose --package-path "${package}" --scratch-path "${folder}/build" \
    > "${log}" 2>&1 || {
    cat "${log}" >&2
    exit 1
}
if grep --fixed-strings 'warning: ' "${log}" | grep --invert-match --extended-regexp "${MANIFEST_CALL}"; then
    echo "The build has the warnings above." >&2
    exit 1
fi

# Swift Testing runs the tests side by side, so no test can rely on another one
# that ran before it.
swift test --skip-build --package-path "${package}" --scratch-path "${folder}/build"

# The compiler makes the code mark each use of a pointer with `unsafe`, but it does not
# know whether the memory behind it is still there or is freed at all. The C++ code has
# tests of its own for this, which do not reach the Swift code around it. A package
# without the word leaves the memory to the compiler, so it has nothing to find here.
if grep --recursive --quiet --word-regexp --include='*.swift' unsafe "${package}/Sources"; then
    # The library that starts the tests never frees a few objects of its own.
    echo "leak:libXCTest" > "${folder}/leaks"
    LSAN_OPTIONS="suppressions=${folder}/leaks" \
        swift test --sanitize=address --package-path "${package}" --scratch-path "${folder}/address"
fi

# The plug-in that expands the macros of Swift Testing can crash when two threads
# start it at once. On one processor SwiftLint uses one thread, which takes no
# longer.
taskset --cpu-list 0 swiftlint analyze --strict --compiler-log-path "${log}" "${package}"
