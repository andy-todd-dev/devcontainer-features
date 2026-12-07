#!/bin/bash

# PUB_CACHE is set in devcontainer.json, which features can't see while the image builds: the build
# activates the packages into ~/.pub-cache, and the postCreateCommand, seeing the real PUB_CACHE,
# activates them again there.

set -e

source dev-container-features-test-lib

# Activated while the image built: the marker is older than the container's first process.
container_start() { echo $(( $(awk '/^btime/ { print $2 }' /proc/stat) + $(awk '{ print $22 }' /proc/1/stat) / $(getconf CLK_TCK) )); }
built_into_image() { [ "$(stat -c %Y "$1")" -lt "$(container_start)" ]; }

check "PUB_CACHE from devcontainer.json" test "${PUB_CACHE}" = /home/vscode/custom-pub-cache
check "activated into PUB_CACHE" test -f /home/vscode/custom-pub-cache/.dart-global-packages
activated_on_create() { ! built_into_image "$1"; }
check "activated when the container was created" activated_on_create /home/vscode/custom-pub-cache/.dart-global-packages
check "markdown on PATH" bash -lc 'which markdown | grep -q "^/home/vscode/custom-pub-cache/bin/"'

reportResults
