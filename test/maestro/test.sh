#!/bin/bash

# This test file will be executed against an auto-generated devcontainer.json that
# includes the 'maestro' Feature with no options.
#
# The value of all options will fall back to the default value in the
# Feature's 'devcontainer-feature.json' — i.e. version="latest".
#
# The base images have no Java, which the feature doesn't install, so this only checks the
# install; the pinned_with_java_feature scenario runs maestro.
#
# This test can be run with the following command:
#
#    devcontainer features test  \
#               --features maestro  \
#               --remote-user root \
#               --skip-scenarios   \
#               --base-image mcr.microsoft.com/devcontainers/base:ubuntu \
#               /path/to/this/repo

set -e

source dev-container-features-test-lib

check "maestro on PATH" which maestro
check "maestro launcher executable" test -x /usr/local/maestro/bin/maestro
check "maestro jars present" bash -c "ls /usr/local/maestro/lib/maestro-cli-*.jar"
check "maestro on sudo's PATH" test -x /usr/local/bin/maestro

reportResults
