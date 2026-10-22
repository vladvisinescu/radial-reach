#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
DECK_HOST="${RADIALREACH_DECK_HOST:-steamdeck}"
DECK_SAVES="/home/deck/.local/share/Steam/steamapps/compatdata/108600/pfx/drive_c/users/steamuser/Zomboid/Saves"
SSH_OPTIONS=(-o BatchMode=yes -o ConnectTimeout=10)

python3 "${ROOT}/scripts/migrate-save-mods.py" "${HOME}/Zomboid/Saves" --require-stopped
ssh "${SSH_OPTIONS[@]}" "${DECK_HOST}" "python3 - '${DECK_SAVES}' --require-stopped" \
    < "${ROOT}/scripts/migrate-save-mods.py"
echo '[RadialReach] Project Zomboid was not launched.'
