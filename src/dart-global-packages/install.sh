#!/bin/sh
set -e

# Option values arrive as uppercased env vars; defaults must match devcontainer-feature.json.
PACKAGES=${PACKAGES:-""}
REMOTE_USER=${_REMOTE_USER:-"root"}
SHARE_DIR="/usr/local/share/dart-global-packages"
PUB_CACHE_GROUP="pub-cache"
FEATURE_DIR="$(cd "$(dirname "$0")" && pwd)"

if [ "$(id -u)" -ne 0 ]; then
    echo 'Script must be run as root. Use sudo, su, or add "USER root" to your Dockerfile before running this script.'
    exit 1
fi

# Normalise the list: no whitespace, no empty entries.
PACKAGES=$(echo "${PACKAGES}" | tr -d '[:space:]' | tr -s ',' | sed 's/^,//; s/,$//')

mkdir -p "${SHARE_DIR}"
echo "${PACKAGES}" > "${SHARE_DIR}/packages"
install -m 0755 "${FEATURE_DIR}/activate.sh" "${SHARE_DIR}/activate.sh"

# Put the pub cache's bin directory on PATH for every shell. It's computed when the shell starts,
# because the cache is ${PUB_CACHE:-$HOME/.pub-cache} and neither is known while the image builds.
PATH_SNIPPET="/etc/profile.d/dart-global-packages.sh"
cat > "${PATH_SNIPPET}" << 'SNIPPET'
_dgp_bin="${PUB_CACHE:-${HOME}/.pub-cache}/bin"
case ":${PATH}:" in
    *":${_dgp_bin}:"*) ;;
    *) export PATH="${PATH}:${_dgp_bin}" ;;
esac
unset _dgp_bin
SNIPPET
chmod 0644 "${PATH_SNIPPET}"
# Interactive non-login shells (e.g. VS Code terminals) read these rc files, not /etc/profile.d.
for RC in /etc/bash.bashrc /etc/zsh/zshrc; do
    if [ -f "${RC}" ] && ! grep -q "${PATH_SNIPPET}" "${RC}"; then
        printf '\n[ -f %s ] && . %s\n' "${PATH_SNIPPET}" "${PATH_SNIPPET}" >> "${RC}"
    fi
done

if [ -z "${PACKAGES}" ]; then
    echo "(*) No packages requested; nothing to activate."
    echo "Done!"
    exit 0
fi

if ! command -v dart > /dev/null 2>&1; then
    echo "dart not found on PATH. Install a Dart SDK first, e.g. with the dart or flutter feature." >&2
    exit 1
fi

# Activate now, as the remote user, so the image carries the packages. The postCreateCommand runs
# activate.sh again with the container's final environment: it skips them if they're already in
# that cache, and otherwise activates them there (PUB_CACHE set in devcontainer.json, which isn't
# visible here, or a volume hiding the cache).
if [ -n "${PUB_CACHE}" ]; then
    echo "(*) Activating ${PACKAGES} into ${PUB_CACHE} as ${REMOTE_USER}..."
    mkdir -p "${PUB_CACHE}"
    if [ "${REMOTE_USER}" = "root" ]; then
        "${SHARE_DIR}/activate.sh"
    else
        # Ownership alone isn't enough: on Linux hosts the dev container CLI changes the remote
        # user's UID to match the host user's after this runs, and only re-owns their home folder.
        # Group membership survives that, so the cache is shared through a group, as the official
        # features do.
        if ! getent group "${PUB_CACHE_GROUP}" > /dev/null; then
            groupadd -r "${PUB_CACHE_GROUP}"
        fi
        usermod -a -G "${PUB_CACHE_GROUP}" "${REMOTE_USER}"
        share_with_group() {
            chown -R "${REMOTE_USER}:${PUB_CACHE_GROUP}" "${PUB_CACHE}"
            chmod -R g+rwX "${PUB_CACHE}"
            find "${PUB_CACHE}" -type d -exec chmod g+s {} +
        }
        # Before activating, so new files inherit the group (setgid) and stay group-writable
        # (umask)...
        share_with_group
        su "${REMOTE_USER}" -s /bin/sh -c "umask 0002; PUB_CACHE='${PUB_CACHE}' PATH='${PATH}' '${SHARE_DIR}/activate.sh'"
        # ...and after, for anything dart created with its own permissions.
        share_with_group
    fi
else
    # Dart's default cache, ~/.pub-cache, in the remote user's home (not root's, unless the remote
    # user is root). The CLI re-owns the home folder when it changes the UID, so no group is needed.
    REMOTE_HOME=${_REMOTE_USER_HOME:-$(getent passwd "${REMOTE_USER}" | cut -d: -f6)}
    echo "(*) Activating ${PACKAGES} into ${REMOTE_HOME}/.pub-cache as ${REMOTE_USER}..."
    if [ "${REMOTE_USER}" = "root" ]; then
        (unset PUB_CACHE; HOME="${REMOTE_HOME}" "${SHARE_DIR}/activate.sh")
    else
        su "${REMOTE_USER}" -s /bin/sh -c "unset PUB_CACHE; HOME='${REMOTE_HOME}' PATH='${PATH}' '${SHARE_DIR}/activate.sh'"
    fi
fi

echo "Done!"
