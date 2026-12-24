#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
MAC_DEFAULT="${HOME}/Zomboid/mods/default.txt"
source "${ROOT}/scripts/deck-preview.sh"
ACTIVATE="${ROOT}/scripts/activate-default-mod.py"
grep -Fqx 'id=KnoxDeck' "${ROOT}/42/mod.info"
check_deck_preview
# Validate both devices and stopped-game guards before changing either list.
python3 "${ACTIVATE}" "${MAC_DEFAULT}" --check
ssh "${SSH_OPTIONS[@]}" "${DECK_HOST}" "python3 - '${DECK_DEFAULT}' --check" < "${ACTIVATE}"
python3 "${ACTIVATE}" "${MAC_DEFAULT}"
ssh "${SSH_OPTIONS[@]}" "${DECK_HOST}" "python3 - '${DECK_DEFAULT}'" < "${ACTIVATE}"
echo '[KnoxDeck] Enabled on Mac and in Living World on Deck. Per-file backups preserved.'
echo '[KnoxDeck] Project Zomboid was not launched.'
