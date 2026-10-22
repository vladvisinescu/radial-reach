#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
MAC_MOD="${HOME}/Zomboid/mods/RadialReach"
DECK_HOST="${RADIALREACH_DECK_HOST:-steamdeck}"
STEAM_ROOT="/home/deck/.local/share/Steam"
PZ_ROOT="${STEAM_ROOT}/steamapps/compatdata/108600/pfx/drive_c/users/steamuser/Zomboid"
DECK_MOD="${PZ_ROOT}/mods/RadialReach"
SSH_OPTIONS=(-o BatchMode=yes -o ConnectTimeout=10)

grep -Fqx 'id=KnoxDeck' "${ROOT}/42/mod.info"
test -d "${MAC_MOD}/42"
if [[ "${ROOT}" != "${MAC_MOD}" ]]; then
    rsync -a --delete --exclude=.DS_Store "${ROOT}/42/" "${MAC_MOD}/42/"
fi
mac_differences=$(rsync -acni --delete --exclude=.DS_Store "${ROOT}/42/" "${MAC_MOD}/42/")
if [[ -n "${mac_differences}" ]]; then
    printf '%s\n' "${mac_differences}" >&2
    echo '[RadialReach] Mac payload parity failed.' >&2
    exit 1
fi
echo '[RadialReach] Mac payload matches by checksum.'

ssh "${SSH_OPTIONS[@]}" "${DECK_HOST}" "set -eu
test -f '${STEAM_ROOT}/steamapps/libraryfolders.vdf'
test -f '${STEAM_ROOT}/steamapps/appmanifest_108600.acf'
test -d '${PZ_ROOT}'
mkdir -p '${DECK_MOD}/42'"
rsync -a --delete --exclude=.DS_Store -e 'ssh -o BatchMode=yes -o ConnectTimeout=10' \
    "${ROOT}/42/" "${DECK_HOST}:${DECK_MOD}/42/"
deck_differences=$(rsync -acni --delete --exclude=.DS_Store \
    -e 'ssh -o BatchMode=yes -o ConnectTimeout=10' \
    "${ROOT}/42/" "${DECK_HOST}:${DECK_MOD}/42/")
if [[ -n "${deck_differences}" ]]; then
    printf '%s\n' "${deck_differences}" >&2
    echo '[RadialReach] Deck payload parity failed.' >&2
    exit 1
fi
echo '[RadialReach] Deck payload matches by checksum; mod enablement was not changed.'
echo '[RadialReach] Project Zomboid was not launched.'
