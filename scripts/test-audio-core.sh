#!/bin/bash
# Runs one kind of check of the C++ part of Packages/AudioEngine and fails on every
# finding. The checks exclude each other, so each has its own build.
#
# scripts/test-audio-core.sh lint      format, warnings of the compiler, clang-tidy
# scripts/test-audio-core.sh gcc       warnings of a second compiler, tests
# scripts/test-audio-core.sh address   tests that find wrong accesses and undefined behavior
# scripts/test-audio-core.sh thread    tests that find data races
# scripts/test-audio-core.sh realtime  tests that find anything in the callback that can wait
# scripts/test-audio-core.sh memory    tests that find reads of values never written
#
# scripts/install-cpp-tools.sh installs the tools.
set -euo pipefail

cd "$(dirname "$0")/.."
package=Packages/AudioEngine
run="${1:-}"
build="build/audio-core/${run}"

# Catch2 finds tests without a check and runs them in random order.
catch2_version=3.16.1
catch2="build/catch2-${catch2_version}"

fetch_catch2() {
    mkdir -p "${catch2}"
    local address="https://raw.githubusercontent.com/catchorg/Catch2/v${catch2_version}/extras"
    local file
    for file in catch_amalgamated.hpp catch_amalgamated.cpp; do
        [[ -f "${catch2}/${file}" ]] ||
            curl --fail --silent --show-error --location \
                --retry 5 --retry-all-errors --output "${catch2}/${file}" \
                "${address}/${file}"
    done
    (
        cd "${catch2}"
        sha256sum --check --strict --quiet <<'EOF'
f354576b9fe94f110dc4cc2210e6288c8d4915132f9ff97a57e61798eb9ad541  catch_amalgamated.hpp
51cbc6feeb16cdc8f37d757161526983409b4a82f96463f886e65528a2eff39b  catch_amalgamated.cpp
EOF
    )
}

# Builds everything with the C compiler, the C++ compiler, flags and sanitizers given.
build_with() {
    cmake -S "${package}" -B "${build}" -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo \
        -DCMAKE_C_COMPILER="$1" -DCMAKE_CXX_COMPILER="$2" -DCMAKE_CXX_FLAGS="$3" \
        -DSANITIZERS="$4" -DCATCH2_DIRECTORY="${PWD}/${catch2}"
    cmake --build "${build}"
}

build_with_clang() {
    build_with clang-22 clang++-22 -stdlib=libc++ "$1"
}

# Runs all tests in as many parts at once as there are processors, with the command
# given in front. The parts share one seed, so together they run every test.
run_tests() {
    local seed="${RANDOM}" parts part
    parts="$(nproc)"
    local -a pids=()
    for ((part = 0; part < parts; ++part)); do
        "$@" "${build}/audio_core_tests" --order rand --rng-seed "${seed}" \
            --shard-count "${parts}" --shard-index "${part}" \
            --warn NoAssertions > "${build}/part-${part}.log" 2>&1 &
        pids+=("$!")
    done
    local failed=0 pid
    for pid in "${pids[@]}"; do
        wait "${pid}" || failed=1
    done
    cat "${build}"/part-*.log
    return "${failed}"
}

# Fills the lists `files` with every C and C++ file of the package folder given and
# `sources` with those of them that the compiler starts from.
list_files() {
    local list file
    list="$(find "$1/Sources/AudioCore" "$1/Tests/AudioCoreTests" -type f \
        \( -name '*.cpp' -o -name '*.c' -o -name '*.hpp' -o -name '*.h' \))"
    mapfile -t files <<< "${list}"
    sources=()
    for file in "${files[@]}"; do
        if [[ "${file}" == *.cpp || "${file}" == *.c ]]; then
            sources+=("${file}")
        fi
    done
}

# Runs clang-tidy with a build folder and more options on the list `sources`, as many
# at once as there are processors.
run_clang_tidy() {
    local jobs
    jobs="$(nproc)"
    printf '%s\0' "${sources[@]}" | xargs --null --max-procs="${jobs}" --max-args=1 \
        clang-tidy-22 -p "$1" --quiet "${@:2}"
}

# clang-tidy looks at the includes of the file that it starts from, and never at those of a
# header. So this starts from each header, without the warnings about macros that only
# another file uses. The header of the library has nothing but its include.
check_includes_of_headers() {
    local file
    local -a sources=()
    for file in "${files[@]}"; do
        if [[ "${file}" == *.hpp && "${file}" != */signalsmith.hpp ]]; then
            sources+=("${file}")
        fi
    done
    run_clang_tidy "${build}" '--warnings-as-errors=*' '--checks=-*,misc-include-cleaner' \
        --extra-arg=-Wno-unused-macros
}

# No tool reports a suppression that is no longer needed. So this looks at a copy
# without any suppression and compares its findings with the places of ours.
check_suppressions() {
    local bare="${build}/bare" copy
    copy="${bare}/copy"
    rm -rf "${bare}"
    mkdir -p "${bare}"
    cp -R "${package}" "${copy}"
    local -a files sources
    list_files "${copy}"
    sed --in-place 's/NOLINT/NO-LINT/; s,^#pragma clang diagnostic ignored,//&,' "${files[@]}"
    cmake -S "${copy}" -B "${bare}/build" -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo \
        -DCMAKE_C_COMPILER=clang-22 -DCMAKE_CXX_COMPILER=clang++-22 \
        -DCMAKE_CXX_FLAGS=-stdlib=libc++ -DCATCH2_DIRECTORY="${PWD}/${catch2}" > /dev/null
    run_clang_tidy "${bare}/build" '--warnings-as-errors=-*' > "${bare}/tidy.log" \
        2> "${bare}/tidy-errors.log"
    sed --quiet "s,^${PWD}/${copy}/,,p" "${bare}/tidy.log" > "${bare}/findings.txt"
    (
        cd "${package}"
        grep --recursive --line-number --extended-regexp 'NOLINT|#pragma clang diagnostic' \
            Sources/AudioCore Tests/AudioCoreTests
    ) > "${bare}/suppressions.txt"
    awk -f scripts/stale-suppressions.awk "${bare}/findings.txt" "${bare}/suppressions.txt"
}

lint() {
    local -a files sources
    list_files "${package}"
    clang-format-22 --dry-run -Werror "${files[@]}"
    build_with_clang ""
    # A name that clang-tidy does not know switches nothing on or off.
    (cd "${package}" && clang-tidy-22 --verify-config)
    (cd "${package}/Tests/AudioCoreTests" && clang-tidy-22 --verify-config)
    run_clang_tidy "${build}" '--warnings-as-errors=*'
    clang-tidy-22 -p "${build}" --quiet '--warnings-as-errors=*' '--exclude-header-filter=^$' \
        "${package}/Tests/AudioCoreTests/c_interface.c"
    check_includes_of_headers
    check_suppressions
}

case "${run}" in
    lint | gcc | address | thread | realtime | memory) fetch_catch2 ;;
    *)
        echo "Usage: scripts/test-audio-core.sh lint|gcc|address|thread|realtime|memory" >&2
        exit 2
        ;;
esac

case "${run}" in
    lint)
        lint
        ;;
    gcc)
        build_with gcc-15 g++-15 "" ""
        run_tests
        ;;
    address)
        build_with_clang address,undefined
        run_tests
        ;;
    thread)
        build_with_clang thread
        run_tests
        ;;
    realtime)
        build_with_clang realtime
        run_tests
        ;;
    memory)
        # Valgrind takes the place of MemorySanitizer, which reports false findings unless
        # the standard library is built for it as well. TypeSanitizer has no run: it is
        # still in development and reports members of a struct inside of a std::array.
        build_with_clang ""
        run_tests valgrind --quiet --fair-sched=yes --error-exitcode=9
        ;;
    *) ;;
esac
