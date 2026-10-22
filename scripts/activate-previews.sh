#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
MAC_DEFAULT="${HOME}/Zomboid/mods/default.txt"
DECK_HOST="${RADIALREACH_DECK_HOST:-steamdeck}"
DECK_DEFAULT="/home/deck/.local/share/Steam/steamapps/compatdata/108600/pfx/drive_c/users/steamuser/Zomboid/mods/default.txt"
DECK_MOD="/home/deck/.local/share/Steam/steamapps/compatdata/108600/pfx/drive_c/users/steamuser/Zomboid/mods/RadialReach"
SSH_OPTIONS=(-o BatchMode=yes -o ConnectTimeout=10)
MIGRATE="${ROOT}/scripts/migrate-save-mods.py"
grep -Fqx 'id=KnoxDeck' "${ROOT}/42/mod.info"
ssh "${SSH_OPTIONS[@]}" "${DECK_HOST}" "grep -Fqx 'id=KnoxDeck' '${DECK_MOD}/42/mod.info'"
# Validate both devices and stopped-game guards before changing either list.
python3 "${MIGRATE}" "${MAC_DEFAULT}" --enable --check --require-stopped
ssh "${SSH_OPTIONS[@]}" "${DECK_HOST}" "python3 - '${DECK_DEFAULT}' --enable --check --require-stopped" < "${MIGRATE}"
python3 "${MIGRATE}" "${MAC_DEFAULT}" --enable --require-stopped
ssh "${SSH_OPTIONS[@]}" "${DECK_HOST}" "python3 - '${DECK_DEFAULT}' --enable --require-stopped" < "${MIGRATE}"
echo '[KnoxDeck] Enabled globally on Mac and Deck; per-file backups preserved.'
echo '[KnoxDeck] Project Zomboid was not launched.'
