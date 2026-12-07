#!/bin/bash

# PUB_CACHE isn't set, so the packages are activated into the remote user's ~/.pub-cache while the
# image builds, and the postCreateCommand finds them already there.

set -e

source dev-container-features-test-lib

# Activated while the image built: the marker is older than the container's first process.
container_start() { echo $(( $(awk '/^btime/ { print $2 }' /proc/stat) + $(awk '{ print $22 }' /proc/1/stat) / $(getconf CLK_TCK) )); }
built_into_image() { [ "$(stat -c %Y "$1")" -lt "$(container_start)" ]; }

check "PUB_CACHE unset" test -z "${PUB_CACHE}"
check "activated into ~/.pub-cache" test -f "${HOME}/.pub-cache/.dart-global-packages"
check "activated while the image built" built_into_image "${HOME}/.pub-cache/.dart-global-packages"
check "cache owned by remote user" test "$(stat -c %u "${HOME}/.pub-cache")" = "$(id -u)"
check "pinned version" bash -lc 'dart pub global list | grep -qx "markdown 7.3.0"'
check "unpinned package" bash -lc 'dart pub global list | grep -q "^coverage "'
check "markdown on PATH" bash -lc 'which markdown'
check "markdown runs" bash -lc 'echo "# hi" | markdown | grep -q "<h1>hi</h1>"'
check "coverage executables on PATH" bash -lc 'which format_coverage collect_coverage'
check "remote user can activate more" bash -lc 'dart pub global activate markdown 7.3.1 && dart pub global list | grep -qx "markdown 7.3.1"'

reportResults
