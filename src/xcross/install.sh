#!/bin/sh
set -e

# Option values arrive as uppercased env vars; defaults must match devcontainer-feature.json.
VERSION=${VERSION:-"latest"}
LLVM_VERSION=${LLVMVERSION:-"latest"}
PYMOBILEDEVICE3_VERSION=${PYMOBILEDEVICE3VERSION:-"latest"}
XCODE_XIP_URL=${XCODEXIPURL:-""}
XCODE_XIP_SHA256=${XCODEXIPSHA256:-""}

INSTALL_DIR="/usr/local/xcross"
LLVM_LINK="${INSTALL_DIR}/llvm"
SDK_DIR="${INSTALL_DIR}/swift-sdks"
SHARE_DIR="${INSTALL_DIR}/share"
RELEASES_URL="https://github.com/arxdeus/xcross/releases"
LLVM_SCRIPT_URL="https://apt.llvm.org/llvm.sh"
LLVM_KEY_URL="https://apt.llvm.org/llvm-snapshot.gpg.key"
LLVM_KEYRING="/usr/share/keyrings/apt.llvm.org.gpg"
LLVM_SOURCES_LIST="/etc/apt/sources.list.d/apt.llvm.org.list"
MIN_LLVM_VERSION=20
FEATURE_DIR="$(cd "$(dirname "$0")" && pwd)"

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

# Read in a subshell: /etc/os-release also defines VERSION, which would clobber the option.
ID=$(. /etc/os-release && echo "${ID}")
CODENAME=$(. /etc/os-release && echo "${VERSION_CODENAME}")
case "${ID}" in
    debian | ubuntu) ;;
    *) echo "Unsupported distribution: ${ID}. apt.llvm.org packages Debian and Ubuntu." >&2; exit 1 ;;
esac
if [ -z "${CODENAME}" ]; then
    echo "Unsupported ${ID} release: /etc/os-release has no VERSION_CODENAME." >&2
    exit 1
fi

case "$(dpkg --print-architecture)" in
    amd64) ARCH="x64" ;;
    arm64) ARCH="arm64" ;;
    *) echo "Unsupported architecture: $(dpkg --print-architecture)" >&2; exit 1 ;;
esac

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

# --- xcross -----------------------------------------------------------------------------------

if [ "${VERSION}" = "latest" ]; then
    # The releases/latest page redirects to the newest tag; no API call, so no rate limit.
    VERSION=$(curl -fsSI -o /dev/null -w '%{redirect_url}' "${RELEASES_URL}/latest" | sed 's|.*/tag/||')
fi
TAG="v${VERSION#v}"
ARCHIVE="xcross-linux-${ARCH}.tar.gz"

echo "(*) Installing xcross ${TAG} (arch: ${ARCH})..."

curl -fsSL -o "${TMP_DIR}/${ARCHIVE}" "${RELEASES_URL}/download/${TAG}/${ARCHIVE}"
curl -fsSL -o "${TMP_DIR}/SHA256SUMS.txt" "${RELEASES_URL}/download/${TAG}/SHA256SUMS.txt"
(cd "${TMP_DIR}" && grep " ${ARCHIVE}\$" SHA256SUMS.txt | sha256sum -c -)

# The archive holds bin/ (xcross, xcrun) and lib/, which xcross finds as ../lib from its binary.
mkdir -p "${INSTALL_DIR}"
tar -xzf "${TMP_DIR}/${ARCHIVE}" -C "${INSTALL_DIR}"
# Linked into /usr/local/bin, which is on sudo's secure_path: `sudo xcross tunnel` needs root, and
# sudo ignores the container's PATH. xcross resolves the links to find its ../lib.
for TOOL in "${INSTALL_DIR}"/bin/*; do
    ln -sf "${TOOL}" "/usr/local/bin/$(basename "${TOOL}")"
done

# --- LLVM -------------------------------------------------------------------------------------

# Distro clang is often too old: xcross needs clang 20+ (Xcode 26 headers) with ld64.lld.
if [ "${LLVM_VERSION}" = "latest" ]; then
    LLVM_VERSION=$(curl -fsSL "${LLVM_SCRIPT_URL}" | sed -n 's/^CURRENT_LLVM_STABLE=\([0-9][0-9]*\).*/\1/p')
fi
case "${LLVM_VERSION}" in
    '' | *[!0-9]*) echo "Invalid llvmVersion '${LLVM_VERSION}': expected a major version, e.g. 22." >&2; exit 1 ;;
esac
if [ "${LLVM_VERSION}" -lt "${MIN_LLVM_VERSION}" ]; then
    echo "llvmVersion ${LLVM_VERSION} is too old: xcross needs LLVM ${MIN_LLVM_VERSION} or newer." >&2
    exit 1
fi

echo "(*) Installing LLVM ${LLVM_VERSION} from apt.llvm.org (${CODENAME})..."

# apt.llvm.org rebuilds its packages nightly, so only the major version can be pinned.
curl -fsSL "${LLVM_KEY_URL}" | gpg --dearmor --yes -o "${LLVM_KEYRING}"
echo "deb [signed-by=${LLVM_KEYRING}] https://apt.llvm.org/${CODENAME}/ llvm-toolchain-${CODENAME}-${LLVM_VERSION} main" \
    > "${LLVM_SOURCES_LIST}"
apt-get update -y
apt-get -y install --no-install-recommends "clang-${LLVM_VERSION}" "lld-${LLVM_VERSION}" "llvm-${LLVM_VERSION}"
ln -sfn "/usr/lib/llvm-${LLVM_VERSION}" "${LLVM_LINK}"

# --- pymobiledevice3 --------------------------------------------------------------------------

if [ "${PYMOBILEDEVICE3_VERSION}" = "none" ]; then
    echo "(*) Skipping pymobiledevice3 (pymobiledevice3Version is none)."
else
    check_packages python3 python3-venv pipx
    if [ "${PYMOBILEDEVICE3_VERSION}" = "latest" ]; then
        PYMD_SPEC="pymobiledevice3"
    else
        PYMD_SPEC="pymobiledevice3==${PYMOBILEDEVICE3_VERSION}"
    fi
    echo "(*) Installing ${PYMD_SPEC} with pipx..."
    # Installed for all users, so it also works under sudo (xcross tunnel runs as root).
    PIPX_HOME=/opt/pipx PIPX_BIN_DIR=/usr/local/bin pipx install --force "${PYMD_SPEC}"
fi

# --- Darwin SDK -------------------------------------------------------------------------------

# Built into the image because xcross looks for it in ~/.config/xcross, which is often a volume
# (to keep Apple sign-in across rebuilds); link-sdk.sh links it in when the container is created.
mkdir -p "${SHARE_DIR}"
install -m 0755 "${FEATURE_DIR}/link-sdk.sh" "${SHARE_DIR}/link-sdk.sh"

if [ -n "${XCODE_XIP_URL}" ]; then
    SWIFT=$(command -v swift || true)
    if [ -z "${SWIFT}" ]; then
        echo "xcodeXipUrl is set, but no swift is on PATH: xcross patches the SDK for a Swift toolchain. Add the swift feature." >&2
        exit 1
    fi
    echo "(*) Building the Darwin SDK from ${XCODE_XIP_URL} for $(${SWIFT} --version 2> /dev/null | head -n 1)..."
    curl -fsSL --retry 3 -o "${TMP_DIR}/Xcode.xip" "${XCODE_XIP_URL}"
    # Expected checksum: the option, else <url>.sha256 next to the .xip (sha256sum's output format).
    if [ -z "${XCODE_XIP_SHA256}" ]; then
        XCODE_XIP_SHA256=$(curl -fsSL "${XCODE_XIP_URL}.sha256" 2> /dev/null | awk 'NR == 1 { print $1 }' || true)
        [ -n "${XCODE_XIP_SHA256}" ] && echo "(*) Verifying against ${XCODE_XIP_URL}.sha256."
    fi
    if [ -n "${XCODE_XIP_SHA256}" ]; then
        echo "$(echo "${XCODE_XIP_SHA256}" | tr '[:upper:]' '[:lower:]')  ${TMP_DIR}/Xcode.xip" | sha256sum -c -
    else
        echo "(!) No xcodeXipSha256 and no ${XCODE_XIP_URL}.sha256; the download isn't verified."
    fi
    mkdir -p "${TMP_DIR}/config"
    XDG_CONFIG_HOME="${TMP_DIR}/config" XCROSS_NO_UPDATE_CHECK=1 \
        PATH="${LLVM_LINK}/bin:${PATH}" \
        xcross sdk install "${TMP_DIR}/Xcode.xip"
    rm -f "${TMP_DIR}/Xcode.xip"
    rm -rf "${SDK_DIR}"
    mv "${TMP_DIR}/config/xcross/swift-sdks" "${SDK_DIR}"
else
    echo "(*) xcodeXipUrl is empty; install the Darwin SDK in the container with 'xcross sdk install <Xcode.xip>'."
fi

# Ensure all users can read and execute the install (CI also tests as non-root 'vscode').
chmod -R a+rX,go-w "${INSTALL_DIR}"

# Clean up
rm -rf /var/lib/apt/lists/*

"${LLVM_LINK}/bin/clang" --version | head -n 1
"${INSTALL_DIR}/bin/xcross" --help > /dev/null
echo "Done!"
