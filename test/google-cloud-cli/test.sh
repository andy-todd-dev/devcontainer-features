#!/bin/bash

# This test file will be executed against an auto-generated devcontainer.json that
# includes the 'google-cloud-cli' Feature with no options.
#
# The value of all options will fall back to the default value in the
# Feature's 'devcontainer-feature.json' — i.e. version="latest".
#
# This test can be run with the following command:
#
#    devcontainer features test  \
#               --features google-cloud-cli  \
#               --remote-user root \
#               --skip-scenarios   \
#               --base-image mcr.microsoft.com/devcontainers/base:ubuntu \
#               /path/to/this/repo

set -e

source dev-container-features-test-lib

check "gcloud version" gcloud --version
check "gcloud on PATH" which gcloud
check "gsutil version" gsutil version
check "bq on PATH" which bq

reportResults
