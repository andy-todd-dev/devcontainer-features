#!/bin/bash

# The remote user is root (debian:latest has no other user), so the packages go into /root/.pub-cache
# while the image builds.

set -e

source dev-container-features-test-lib

# Activated while the image built: the marker is older than the container's first process.
container_start() { echo $(( $(awk '/^btime/ { print $2 }' /proc/stat) + $(awk '{ print $22 }' /proc/1/stat) / $(getconf CLK_TCK) )); }
built_into_image() { [ "$(stat -c %Y "$1")" -lt "$(container_start)" ]; }

check "remote user is root" test "$(id -u)" = 0
check "activated into /root/.pub-cache" test -f /root/.pub-cache/.dart-global-packages
check "activated while the image built" built_into_image /root/.pub-cache/.dart-global-packages
check "markdown on PATH" bash -lc 'which markdown | grep -q "^/root/.pub-cache/bin/"'

reportResults
