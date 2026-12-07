#!/bin/sh
# Activates the feature's packages into ${PUB_CACHE:-$HOME/.pub-cache}, as the current user.
# install.sh runs it at build time when PUB_CACHE is set in the image; otherwise it runs as the
# feature's postCreateCommand, when the remote user's home and runtime environment are available.
set -e

SHARE_DIR="/usr/local/share/dart-global-packages"
PACKAGES_FILE="${SHARE_DIR}/packages"
TARGET="${PUB_CACHE:-${HOME}/.pub-cache}"
MARKER="${TARGET}/.dart-global-packages"

PACKAGES=$(cat "${PACKAGES_FILE}" 2> /dev/null || true)
if [ -z "${PACKAGES}" ]; then
    exit 0
fi

# Already activated into this cache (at build time, or by an earlier run with the same list).
if [ "$(cat "${MARKER}" 2> /dev/null)" = "${PACKAGES}" ]; then
    echo "dart-global-packages: already activated in ${TARGET}."
    exit 0
fi

DART=$(command -v dart || true)
if [ -z "${DART}" ]; then
    echo "dart-global-packages: dart not found on PATH. Install a Dart SDK, e.g. with the dart or flutter feature." >&2
    exit 1
fi

echo "${PACKAGES}" | tr ',' '\n' | while read -r SPEC; do
    SPEC=$(echo "${SPEC}" | tr -d '[:space:]')
    [ -z "${SPEC}" ] && continue
    case "${SPEC}" in
        *:*) NAME="${SPEC%%:*}"; CONSTRAINT="${SPEC#*:}" ;;
        *) NAME="${SPEC}"; CONSTRAINT="" ;;
    esac
    echo "dart-global-packages: activating ${NAME} ${CONSTRAINT:-(latest)} into ${TARGET}..."
    if [ -n "${CONSTRAINT}" ]; then
        "${DART}" pub global activate "${NAME}" "${CONSTRAINT}"
    else
        "${DART}" pub global activate "${NAME}"
    fi
done

mkdir -p "${TARGET}"
echo "${PACKAGES}" > "${MARKER}"
