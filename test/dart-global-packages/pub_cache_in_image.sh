#!/bin/bash

# PUB_CACHE is set in the image (see Dockerfile), so the packages are activated while it builds,
# as the remote user, and the postCreateCommand finds them already there.

set -e

source dev-container-features-test-lib

# Activated while the image built: the marker is older than the container's first process.
container_start() { echo $(( $(awk '/^btime/ { print $2 }' /proc/stat) + $(awk '{ print $22 }' /proc/1/stat) / $(getconf CLK_TCK) )); }
built_into_image() { [ "$(stat -c %Y "$1")" -lt "$(container_start)" ]; }

check "PUB_CACHE set by image" test "${PUB_CACHE}" = /usr/local/share/pub-cache
check "activated into PUB_CACHE" test -f /usr/local/share/pub-cache/.dart-global-packages
check "activated while the image built" built_into_image /usr/local/share/pub-cache/.dart-global-packages
check "nothing in ~/.pub-cache" test ! -e "${HOME}/.pub-cache"
check "remote user in pub-cache group" bash -c 'id -nG | tr " " "\\n" | grep -qx pub-cache'
check "cache writable by remote user" test -w /usr/local/share/pub-cache/global_packages
check "pinned version" bash -lc 'dart pub global list | grep -qx "markdown 7.3.0"'
check "markdown on PATH" bash -lc 'which markdown | grep -q "^/usr/local/share/pub-cache/bin/"'
check "coverage executables on PATH" bash -lc 'which format_coverage collect_coverage'
check "remote user can activate more" bash -lc 'dart pub global activate markdown 7.3.1 && dart pub global list | grep -qx "markdown 7.3.1"'

reportResults
