#!/bin/bash

# This test file will be executed against an auto-generated devcontainer.json that
# includes the 'xcross' Feature with no options.
#
# The value of all options will fall back to the default value in the
# Feature's 'devcontainer-feature.json' — i.e. version="latest", llvmVersion="latest",
# pymobiledevice3Version="latest", and no Xcode .xip, so no Darwin SDK.
#
# This test can be run with the following command:
#
#    devcontainer features test  \
#               --features xcross  \
#               --remote-user root \
#               --skip-scenarios   \
#               --base-image mcr.microsoft.com/devcontainers/base:ubuntu \
#               /path/to/this/repo

set -e

source dev-container-features-test-lib

check "xcross on PATH" which xcross
check "xcross runs" xcross --help
check "xcrun on PATH" which xcrun
check "xcross in /usr/local/bin" test "$(command -v xcross)" = /usr/local/bin/xcross
# sudo replaces PATH with secure_path; xcross tunnel runs under sudo.
if command -v sudo > /dev/null && [ "$(id -u)" != 0 ]; then
    check "xcross runs under sudo" sudo -n xcross --help
fi
check "clang is LLVM 20+" bash -c 'v=$(clang --version | sed -n "1s/.*version \([0-9][0-9]*\).*/\1/p"); [ "$v" -ge 20 ]'
check "clang from xcross LLVM" bash -c 'which clang | grep -q "^/usr/local/xcross/llvm/bin/"'
check "ld64.lld on PATH" ld64.lld --version
check "llvm-ar on PATH" which llvm-ar
check "pymobiledevice3 runs" pymobiledevice3 --help
check "no SDK in image" test ! -e /usr/local/xcross/swift-sdks
check "SDK link is a no-op" /usr/local/xcross/share/link-sdk.sh

reportResults
