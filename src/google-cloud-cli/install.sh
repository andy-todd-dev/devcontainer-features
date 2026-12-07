#!/bin/sh
set -e

# Option values arrive as uppercased env vars; defaults must match devcontainer-feature.json.
VERSION=${VERSION:-"latest"}
KEYRING="/usr/share/keyrings/cloud.google.gpg"
SOURCES_LIST="/etc/apt/sources.list.d/google-cloud-sdk.list"
REPO_KEY_URL="https://packages.cloud.google.com/apt/doc/apt-key.gpg"
REPO_URL="https://packages.cloud.google.com/apt"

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
check_packages curl ca-certificates gnupg

case "$(dpkg --print-architecture)" in
    amd64 | arm64) ;;
    *) echo "Unsupported architecture: $(dpkg --print-architecture)" >&2; exit 1 ;;
esac

# Register Google's apt repository with a signed-by keyring (apt-key was removed in Debian trixie).
curl -fsSL "${REPO_KEY_URL}" | gpg --dearmor --yes -o "${KEYRING}"
echo "deb [signed-by=${KEYRING}] ${REPO_URL} cloud-sdk main" > "${SOURCES_LIST}"
apt-get update -y

if [ "${VERSION}" = "latest" ]; then
    VERSION=$(apt-cache policy google-cloud-cli | awk '/Candidate:/ { sub(/-0$/, "", $2); print $2 }')
    if [ -z "${VERSION}" ] || [ "${VERSION}" = "(none)" ]; then
        echo "Could not resolve the latest google-cloud-cli version from ${REPO_URL}" >&2
        exit 1
    fi
fi

echo "(*) Installing Google Cloud CLI version ${VERSION}..."

apt-get -y install --no-install-recommends "google-cloud-cli=${VERSION}-0"

# Clean up
rm -rf /var/lib/apt/lists/*

echo "Done!"
