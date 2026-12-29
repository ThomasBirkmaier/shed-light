#!/bin/bash
# Tests, analyzes or archives the app, and fails on every warning of the build.
#
# scripts/build-app.sh test <folder>
# scripts/build-app.sh analyze <folder>
# scripts/build-app.sh archive <folder> <build number>
#
# The folder receives the log and the results. It must not hold those of an
# earlier run, because Xcode does not replace them.
set -euo pipefail

cd "$(dirname "$0")/.."

# Explains the call and ends the script.
usage() {
    echo "Usage: scripts/build-app.sh test <folder>" >&2
    echo "       scripts/build-app.sh analyze <folder>" >&2
    echo "       scripts/build-app.sh archive <folder> <build number>" >&2
    exit 2
}

# A warning of a tool that looks for App Intents, for every app that has none.
readonly NO_APP_INTENTS="warning: Metadata extraction skipped, no AppIntents.framework dependency found"

# The iOS version that the tests run on. Xcode brings it along.
readonly SIMULATED_SYSTEM="com.apple.CoreSimulator.SimRuntime.iOS-27-2"

# Runs xcodebuild, keeps its log, and refuses each warning in it. The settings
# that turn warnings into errors reach the compiler, but not every other tool.
build() {
    local log="${folder}/$1.log"
    xcodebuild "$@" -project ShedLight.xcodeproj -scheme ShedLight \
        -derivedDataPath "${folder}/DerivedData" 2>&1 | tee "${log}"
    if grep --fixed-strings 'warning: ' "${log}" | grep --invert-match --fixed-strings "${NO_APP_INTENTS}"; then
        echo "The build has the warnings above." >&2
        exit 1
    fi
}

# Creates a simulator that lasts until the end of the script, and builds the app
# with its tests for it.
build_for_simulator() {
    simulator="$(xcrun simctl create "ShedLight tests" "iPhone 17" "${SIMULATED_SYSTEM}")"
    trap 'xcrun simctl delete "${simulator}"' EXIT
    build build-for-testing -destination "platform=iOS Simulator,id=${simulator}"
}

# Runs the tests of one target in the simulator and keeps their results.
run_tests() {
    build test-without-building -destination "platform=iOS Simulator,id=${simulator}" \
        -only-testing:"$1" -resultBundlePath "${folder}/$1.xcresult" \
        -test-timeouts-enabled YES -default-test-execution-time-allowance 180
}

# Runs the rules of SwiftLint that need the types of the last build.
#
# SwiftLint repeats each call of the compiler inside its own process and crashes
# there as soon as a macro of Xcode comes along. A server of its own for the
# macros, which each call names first, keeps them out of that process.
analyze() {
    local calls="${folder}/calls.log" swiftc tools plugins flags=""
    swiftc="$(xcrun --find swiftc)"
    tools="${swiftc%/bin/swiftc}"
    for plugins in "${tools}/lib/swift/host/plugins/testing" "${tools}/lib/swift/host/plugins"; do
        flags+=" -external-plugin-path ${plugins}#${tools}/bin/swift-plugin-server"
    done
    sed -E "s@(/usr/bin/swiftc) @\\1${flags} @" "${folder}/build-for-testing.log" > "${calls}"
    if ! grep --quiet --fixed-strings -- "${flags}" "${calls}"; then
        echo "The log of the build names no call of the compiler." >&2
        exit 1
    fi
    swiftlint analyze --strict --compiler-log-path "${calls}"
}

[[ $# -ge 2 ]] || usage
folder="$2"
mkdir -p "${folder}"

case "$1" in
    test)
        [[ $# -eq 2 ]] || usage
        build_for_simulator
        # A new simulator needs minutes for its first start. A test that waits for
        # it runs out of time, and a build next to it takes much longer.
        echo "Starting a new simulator"
        xcrun simctl bootstatus "${simulator}" -b > "${folder}/start.log"
        # The tests of the app run inside of it. When those of the interface follow in
        # the same call, their first start of the app hangs now and then until it runs
        # out of time, probably because Xcode still ends the app from before. Even in a
        # call of their own, they sometimes find a system that starts the app no more.
        # So the simulator starts again in between.
        run_tests AppTests
        xcrun simctl shutdown "${simulator}"
        xcrun simctl bootstatus "${simulator}" -b >> "${folder}/start.log"
        run_tests AppUITests
        ;;
    analyze)
        [[ $# -eq 2 ]] || usage
        build_for_simulator
        analyze
        ;;
    archive)
        [[ $# -eq 3 ]] || usage
        [[ "$3" =~ ^[1-9][0-9]*(\.[1-9][0-9]*)?$ ]] || usage
        build archive -destination "generic/platform=iOS" \
            -archivePath "${folder}/ShedLight.xcarchive" \
            CODE_SIGNING_ALLOWED=NO CURRENT_PROJECT_VERSION="$3"
        # An archive without a signature names nothing that the app may use, such as
        # its folder in iCloud, and the export would leave it out without a word. A
        # signature without a certificate carries the list until then.
        codesign --force --sign - --generate-entitlement-der \
            --entitlements Configuration/ShedLight.entitlements \
            "${folder}/ShedLight.xcarchive/Products/Applications/ShedLight.app"
        ;;
    *) usage ;;
esac
