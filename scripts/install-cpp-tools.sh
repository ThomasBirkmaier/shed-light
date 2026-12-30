#!/bin/bash
# Installs the C++ tools for scripts/test-audio-core.sh, in a container of Ubuntu 26.04
# that serves nothing else.
#
# The packages come from the archive as it stood at one moment, so every run gets the
# same versions; apt checks each of them against the signed list of that moment.
set -euo pipefail

moment=20261220T000000Z

# Runs apt-get until it succeeds, for a few minutes at most.
#
# At times, the archive of a moment refuses some of the files with the status 503. apt keeps
# the files that came, so each round needs fewer of them.
apt_retry() {
    local round
    for round in {1..15}; do
        if apt-get "$@"; then
            return 0
        fi
        printf 'apt-get %s: round %d did not get all files.\n' "$1" "${round}" >&2
        sleep 20
    done
    return 1
}

export DEBIAN_FRONTEND=noninteractive
# The addresses of that moment need the certificates of the image's own archive.
apt-get update --quiet=2
apt-get install --quiet=2 --yes --no-install-recommends ca-certificates
rm --force /etc/apt/sources.list.d/*.sources
cat > /etc/apt/sources.list.d/moment.sources <<EOF
Types: deb
URIs: https://snapshot.ubuntu.com/ubuntu/${moment}/
Suites: resolute resolute-updates resolute-security
Components: main universe
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
EOF
apt_retry update --quiet=2 --error-on=any
readonly tools=(
    clang-22 clang-format-22 clang-tidy-22 cmake curl g++-15 libc++-22-dev
    libc++abi-22-dev libclang-rt-22-dev llvm-22 ninja-build valgrind
)
apt_retry install --quiet=2 --yes --no-install-recommends --download-only "${tools[@]}"
apt-get install --quiet=2 --yes --no-install-recommends "${tools[@]}"
