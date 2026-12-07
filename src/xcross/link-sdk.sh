#!/bin/sh
# Links the Darwin SDK built into the image into xcross's config directory, where xcross looks for
# it. Runs as the feature's postCreateCommand: that directory is often a volume (to keep Apple
# sign-in across rebuilds), so the image can't put the SDK there itself. Never fails creation.

IMAGE_SDK_DIR="/usr/local/xcross/swift-sdks"
XCROSS_DIR="${XDG_CONFIG_HOME:-${HOME}/.config}/xcross"
USER_SDK_DIR="${XCROSS_DIR}/swift-sdks"

warn() { echo "xcross SDK: $*" >&2; }

if [ ! -d "${IMAGE_SDK_DIR}" ]; then
    echo "xcross SDK: none in the image (xcodeXipUrl is empty); install it with 'xcross sdk install <Xcode.xip>'."
    exit 0
fi

if [ "$(readlink "${USER_SDK_DIR}")" = "${IMAGE_SDK_DIR}" ]; then
    echo "xcross SDK: already linked to the image's SDK."
    exit 0
fi

# A volume mounted there can still be root-owned when feature lifecycle commands run.
if ! mkdir -p "${XCROSS_DIR}" 2> /dev/null || [ ! -w "${XCROSS_DIR}" ]; then
    # -n: never wait for a password nobody can type during container creation.
    { sudo -n mkdir -p "${XCROSS_DIR}" && sudo -n chown "$(id -u):$(id -g)" "${XCROSS_DIR}"; } 2> /dev/null
    if [ ! -w "${XCROSS_DIR}" ]; then
        warn "can't write to ${XCROSS_DIR}; not linking."
        exit 0
    fi
fi

# A real directory here is an SDK installed by hand: leave it alone. Only an old link is replaced.
if [ -L "${USER_SDK_DIR}" ]; then
    echo "xcross SDK: replacing the link at ${USER_SDK_DIR} with one to the image's SDK."
    rm -f "${USER_SDK_DIR}" || { warn "can't remove the link at ${USER_SDK_DIR}; not linking."; exit 0; }
elif [ -e "${USER_SDK_DIR}" ]; then
    warn "${USER_SDK_DIR} already holds an SDK, so the image's SDK isn't linked."
    warn "To use the image's SDK, remove it and run $0 again."
    exit 0
fi

if ln -s "${IMAGE_SDK_DIR}" "${USER_SDK_DIR}" 2> /dev/null; then
    echo "xcross SDK: linked ${USER_SDK_DIR} -> ${IMAGE_SDK_DIR}."
else
    warn "can't create ${USER_SDK_DIR}; not linking."
fi
exit 0
