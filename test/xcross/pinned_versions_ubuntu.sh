#!/bin/bash

# Pinned xcross and LLVM versions on Ubuntu, with pymobiledevice3 left out.

set -e

source dev-container-features-test-lib

check "xcross runs" xcross --help
check "xcross 2.1.3" bash -c 'xcross --version 2>&1 | grep -q "2\.1\.3"'
check "clang is LLVM 21" bash -c 'clang --version | head -n 1 | grep -q "version 21\."'
check "ld64.lld on PATH" ld64.lld --version
check "no pymobiledevice3" bash -c '! command -v pymobiledevice3'

reportResults
