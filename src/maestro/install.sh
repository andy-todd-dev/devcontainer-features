#!/bin/sh
set -e

# Option values arrive as uppercased env vars; defaults must match devcontainer-feature.json.
VERSION=${VERSION:-"latest"}

INSTALL_DIR="/usr/local/maestro"
RELEASES_URL="https://github.com/mobile-dev-inc/maestro/releases"
MIN_JAVA_VERSION=17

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
check_packages curl ca-certificates unzip

# --- Java -------------------------------------------------------------------------------------

# The Java feature (installsAfter) puts its java on PATH through containerEnv, so it's found here.
if [ -n "${JAVA_HOME}" ] && [ -x "${JAVA_HOME}/bin/java" ]; then
    JAVA="${JAVA_HOME}/bin/java"
else
    JAVA=$(command -v java || true)
fi

if [ -z "${JAVA}" ]; then
    echo "(!) No java on PATH: Maestro won't run until Java ${MIN_JAVA_VERSION}+ is set up, e.g. with the java feature."
fi

if [ -n "${JAVA}" ]; then
    # `java -version` prints e.g. 'openjdk version "17.0.12"' (or "1.8.0_x" for Java 8) to stderr.
    JAVA_VERSION=$("${JAVA}" -version 2>&1 | sed -n 's/.*version "\([0-9][0-9]*\)\.\{0,1\}\([0-9]*\).*/\1 \2/p' | head -n 1)
    JAVA_MAJOR=${JAVA_VERSION%% *}
    [ "${JAVA_MAJOR}" = "1" ] && JAVA_MAJOR=${JAVA_VERSION##* }
    if [ -n "${JAVA_MAJOR}" ] && [ "${JAVA_MAJOR}" -lt "${MIN_JAVA_VERSION}" ]; then
        echo "(!) ${JAVA} is Java ${JAVA_MAJOR}; Maestro needs Java ${MIN_JAVA_VERSION} or newer."
    fi
fi

# --- Maestro ----------------------------------------------------------------------------------

if [ "${VERSION}" = "latest" ]; then
    # The releases/latest page redirects to the newest tag; no API call, so no rate limit.
    VERSION=$(curl -fsSI -o /dev/null -w '%{redirect_url}' "${RELEASES_URL}/latest" | sed 's|.*/tag/||')
fi
VERSION=${VERSION#cli-}
TAG="cli-${VERSION}"

echo "(*) Installing Maestro CLI ${VERSION}..."

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

curl -fsSL -o "${TMP_DIR}/maestro.zip" "${RELEASES_URL}/download/${TAG}/maestro.zip"
curl -fsSL -o "${TMP_DIR}/checksums_sha256.txt" "${RELEASES_URL}/download/${TAG}/checksums_sha256.txt"
(cd "${TMP_DIR}" && grep ' maestro\.zip$' checksums_sha256.txt | head -n 1 | sha256sum -c -)

# The archive holds a top-level maestro/ directory with bin/ and lib/.
rm -rf "${INSTALL_DIR}"
unzip -q "${TMP_DIR}/maestro.zip" -d "${TMP_DIR}/extract"
mv "${TMP_DIR}/extract/maestro" "${INSTALL_DIR}"

# Linked into /usr/local/bin, which is on sudo's secure_path (sudo ignores the container's PATH).
# The launcher resolves the link to find its ../lib.
ln -sf "${INSTALL_DIR}/bin/maestro" /usr/local/bin/maestro

# Ensure all users can read and execute the install (CI also tests as non-root 'vscode').
chmod -R a+rX,go-w "${INSTALL_DIR}"

# Clean up
rm -rf /var/lib/apt/lists/*

if [ -n "${JAVA}" ]; then
    # Opted out only for this build-time check; the container's own setting is left to the user.
    MAESTRO_CLI_NO_ANALYTICS=1 "${INSTALL_DIR}/bin/maestro" --version
fi
echo "Done!"
