#!/bin/sh
set -e

# Option values arrive as uppercased env vars; defaults must match devcontainer-feature.json.
VERSION=${VERSION:-"latest"}
INSTALL_DIR="/usr/local/swift"
RELEASES_URL="https://www.swift.org/api/v1/install/releases.json"
KEYS_URL="https://www.swift.org/keys/all-keys.asc"

if [ "$(id -u)" -ne 0 ]; then
    echo 'Script must be run as root. Use sudo, su, or add "USER root" to your Dockerfile before running this script.'
    exit 1
fi

# Clean up
rm -rf /var/lib/apt/lists/*

apt_get_update()
{
    if [ "$(find /var/lib/apt/lists/* | wc -l)" = "0" ]; then
        echo "Running apt-get update..."
        apt-get update -y
    fi
}

# Checks if packages are installed and installs them if not
check_packages() {
    if ! dpkg -s "$@" > /dev/null 2>&1; then
        apt_get_update
        apt-get -y install --no-install-recommends "$@"
    fi
}

export DEBIAN_FRONTEND=noninteractive

# Tools this script uses, plus the toolchain's runtime dependencies (from swiftlang/swift-docker).
check_packages curl ca-certificates jq gnupg \
    binutils gcc git libc6-dev libcurl4-openssl-dev libedit-dev libicu-dev libncurses-dev \
    libpython3-dev libsqlite3-dev libxml2-dev pkg-config tzdata uuid-dev zlib1g-dev

# The C++ standard library headers must match the distro's default gcc.
GCC_MAJOR=$(gcc -dumpversion | cut -d. -f1)
check_packages "libstdc++-${GCC_MAJOR}-dev"

# Newer distros split the gold linker out of binutils; Swift still uses it.
if apt-cache policy binutils-gold 2> /dev/null | grep -q 'Candidate: [0-9]'; then
    check_packages binutils-gold
fi

# Map the distro to swift.org's platform naming: debian13, ubuntu24.04, ...
# Read in a subshell: /etc/os-release also defines VERSION, which would clobber the option.
ID=$(. /etc/os-release && echo "${ID}")
VERSION_ID=$(. /etc/os-release && echo "${VERSION_ID}")
case "${ID}" in
    debian)
        PLATFORM_DIR="debian${VERSION_ID%%.*}"
        PLATFORM="${PLATFORM_DIR}"
        ;;
    ubuntu)
        PLATFORM_DIR="ubuntu$(echo "${VERSION_ID}" | tr -d .)"
        PLATFORM="ubuntu${VERSION_ID}"
        ;;
    *) echo "Unsupported distribution: ${ID}. Swift supports Debian and Ubuntu here." >&2; exit 1 ;;
esac
if [ -z "${VERSION_ID}" ]; then
    echo "Unsupported ${ID} release: /etc/os-release has no VERSION_ID (testing or unstable?)." >&2
    exit 1
fi

case "$(dpkg --print-architecture)" in
    amd64) ARCH_SUFFIX="" ;;
    arm64) ARCH_SUFFIX="-aarch64" ;;
    *) echo "Unsupported architecture: $(dpkg --print-architecture)" >&2; exit 1 ;;
esac
PLATFORM_DIR="${PLATFORM_DIR}${ARCH_SUFFIX}"
PLATFORM="${PLATFORM}${ARCH_SUFFIX}"

if [ "${VERSION}" = "latest" ]; then
    VERSION=$(curl -fsSL "${RELEASES_URL}" | jq -r '.[-1].name')
fi

echo "(*) Installing Swift version ${VERSION} (platform: ${PLATFORM})..."

TAG="swift-${VERSION}-RELEASE"
ARCHIVE_URL="https://download.swift.org/swift-${VERSION}-release/${PLATFORM_DIR}/${TAG}/${TAG}-${PLATFORM}.tar.gz"
TMP_DIR="$(mktemp -d)"

curl -fsSL -o "${TMP_DIR}/swift.tar.gz" "${ARCHIVE_URL}"
curl -fsSL -o "${TMP_DIR}/swift.tar.gz.sig" "${ARCHIVE_URL}.sig"

# Verify the toolchain's signature against swift.org's published keys.
export GNUPGHOME="${TMP_DIR}/gnupg"
mkdir -m 0700 "${GNUPGHOME}"
# --compressed: swift.org serves this file gzip-encoded even when the client doesn't ask for it.
curl -fsSL --compressed "${KEYS_URL}" | gpg --batch --quiet --import
gpg --batch --verify "${TMP_DIR}/swift.tar.gz.sig" "${TMP_DIR}/swift.tar.gz"
gpgconf --kill all 2> /dev/null || true

mkdir -p "${INSTALL_DIR}"
tar -xzf "${TMP_DIR}/swift.tar.gz" -C "${INSTALL_DIR}" --strip-components=1
rm -rf "${TMP_DIR}"

# Ensure all users can read and execute the toolchain (CI also tests as non-root 'vscode').
chmod -R a+rX "${INSTALL_DIR}"

# Clean up
rm -rf /var/lib/apt/lists/*

echo "Done!"
