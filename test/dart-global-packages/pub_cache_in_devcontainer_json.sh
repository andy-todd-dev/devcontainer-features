#!/bin/bash

# PUB_CACHE is set in devcontainer.json, which features can't see while the image builds, so
# the packages are activated into it when the container is created.

set -e

source dev-container-features-test-lib

check "PUB_CACHE from devcontainer.json" test "${PUB_CACHE}" = /home/vscode/custom-pub-cache
check "activated into PUB_CACHE" test -f /home/vscode/custom-pub-cache/.dart-global-packages
check "nothing in ~/.pub-cache" test ! -e "${HOME}/.pub-cache"
check "markdown on PATH" bash -lc 'which markdown | grep -q "^/home/vscode/custom-pub-cache/bin/"'

reportResults
