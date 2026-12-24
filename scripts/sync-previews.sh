#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
MAC_MOD="${HOME}/Zomboid/mods/RadialReach"
source "${SCRIPT_DIR}/deck-preview.sh"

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

check_deck_preview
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
echo "[KnoxDeck] Living World payload matches by checksum at ${DECK_MOD}/42. Mod selection unchanged."
echo '[RadialReach] Project Zomboid was not launched.'
