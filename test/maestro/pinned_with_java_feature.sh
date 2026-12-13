#!/bin/bash

# The java feature installs first (installsAfter), so maestro runs on its JDK.

set -e

source dev-container-features-test-lib

check "java comes from the java feature" bash -c "which java | grep -q sdkman"
check "maestro is the pinned version" bash -c "maestro --version | grep -x '2.12.1'"
check "maestro on sudo's PATH" sudo which maestro

reportResults
