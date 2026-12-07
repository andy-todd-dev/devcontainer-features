#!/bin/sh
set -e

# Option values arrive as uppercased env vars; defaults must match devcontainer-feature.json.
VERSION=${VERSION:-"latest"}
INSTALL_DIR="/usr/local/<<install-dir>>"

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

# List every tool this script uses: debian:latest ships with none of them.
check_packages curl ca-certificates jq <<unzip|xz-utils|...>>

# Detect CPU architecture and map to upstream naming
case "$(dpkg --print-architecture)" in
    amd64) ARCH="<<x64|amd64>>" ;;
    arm64) ARCH="<<arm64|aarch64>>" ;;
    *) echo "Unsupported architecture: $(dpkg --print-architecture)" >&2; exit 1 ;;
esac

if [ "${VERSION}" = "latest" ]; then
    VERSION=$(curl -fsSL "<<latest-version-endpoint>>" | jq -r '<<jq-filter>>')
fi

echo "(*) Installing <<Tool>> version ${VERSION} (arch: ${ARCH})..."

ARCHIVE="<<archive-name-using-${VERSION}-and-${ARCH}>>"
TMP_DIR="$(mktemp -d)"

curl -fsSL -o "${TMP_DIR}/${ARCHIVE}" "<<download-url>>/${ARCHIVE}"
mkdir -p "${INSTALL_DIR}"
<<extract, e.g.: tar -xf "${TMP_DIR}/${ARCHIVE}" -C "${INSTALL_DIR}" --strip-components=1>>
rm -rf "${TMP_DIR}"

# Ensure all users can read and execute the install (CI also tests as non-root 'vscode').
# Use a+rwX instead for any directory the tool writes to at runtime.
chmod -R a+rX "${INSTALL_DIR}"

# Clean up
rm -rf /var/lib/apt/lists/*

echo "Done!"
