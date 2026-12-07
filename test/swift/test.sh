#!/bin/bash

# This test file will be executed against an auto-generated devcontainer.json that
# includes the 'swift' Feature with no options.
#
# The value of all options will fall back to the default value in the
# Feature's 'devcontainer-feature.json' — i.e. version="latest".
#
# This test can be run with the following command:
#
#    devcontainer features test  \
#               --features swift  \
#               --remote-user root \
#               --skip-scenarios   \
#               --base-image mcr.microsoft.com/devcontainers/base:ubuntu \
#               /path/to/this/repo

set -e

source dev-container-features-test-lib

check "swift version" swift --version
check "swift on PATH" which swift
check "swiftc on PATH" which swiftc
check "compile and run" bash -c 'cd "$(mktemp -d)" && echo "print(\"hello\")" > hello.swift && swiftc hello.swift -o hello && ./hello | grep -q hello'

reportResults
