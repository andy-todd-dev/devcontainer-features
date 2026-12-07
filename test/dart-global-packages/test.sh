#!/bin/bash

# This test file will be executed against an auto-generated devcontainer.json that
# includes the 'dart-global-packages' Feature with no options.
#
# The value of all options will fall back to the default value in the
# Feature's 'devcontainer-feature.json' — i.e. packages="" — so nothing is activated
# and no Dart SDK is needed. The scenarios in scenarios.json test activation.
#
# This test can be run with the following command:
#
#    devcontainer features test  \
#               --features dart-global-packages  \
#               --remote-user root \
#               --skip-scenarios   \
#               --base-image mcr.microsoft.com/devcontainers/base:ubuntu \
#               /path/to/this/repo

set -e

source dev-container-features-test-lib

check "activate script installed" test -x /usr/local/share/dart-global-packages/activate.sh
check "PATH snippet installed" test -f /etc/profile.d/dart-global-packages.sh
check "pub cache bin on login PATH" bash -lc 'echo ":${PATH}:" | grep -q ":${HOME}/.pub-cache/bin:"'
check "activate is a no-op" /usr/local/share/dart-global-packages/activate.sh

reportResults
