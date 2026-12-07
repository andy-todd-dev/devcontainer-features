#!/bin/bash

# PUB_CACHE isn't set, so the packages are activated into ~/.pub-cache when the container is created.

set -e

source dev-container-features-test-lib

check "PUB_CACHE unset" test -z "${PUB_CACHE}"
check "activated into ~/.pub-cache" test -f "${HOME}/.pub-cache/.dart-global-packages"
check "pinned version" bash -lc 'dart pub global list | grep -qx "markdown 7.3.0"'
check "unpinned package" bash -lc 'dart pub global list | grep -q "^coverage "'
check "markdown on PATH" bash -lc 'which markdown'
check "markdown runs" bash -lc 'echo "# hi" | markdown | grep -q "<h1>hi</h1>"'
check "coverage executables on PATH" bash -lc 'which format_coverage collect_coverage'

reportResults
