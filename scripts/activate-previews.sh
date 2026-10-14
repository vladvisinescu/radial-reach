#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
MAC_DEFAULT="${HOME}/Zomboid/mods/default.txt"
DECK_HOST="${RADIALREACH_DECK_HOST:-steamdeck}"
DECK_DEFAULT="/home/deck/.local/share/Steam/steamapps/compatdata/108600/pfx/drive_c/users/steamuser/Zomboid/mods/default.txt"
SSH_OPTIONS=(-o BatchMode=yes -o ConnectTimeout=10)

grep -Fqx 'id=RadialReach' "${ROOT}/42/mod.info"
test -f "${MAC_DEFAULT}"
ssh "${SSH_OPTIONS[@]}" "${DECK_HOST}" "test -f '${DECK_DEFAULT}'
test -f '/home/deck/.local/share/Steam/steamapps/compatdata/108600/pfx/drive_c/users/steamuser/Zomboid/mods/RadialReach/42/mod.info'
grep -Fqx 'id=RadialReach' '/home/deck/.local/share/Steam/steamapps/compatdata/108600/pfx/drive_c/users/steamuser/Zomboid/mods/RadialReach/42/mod.info'"

mac_old=$(grep -Fc 'mod = DeckHotbarTouch,' "${MAC_DEFAULT}" || true)
mac_new=$(grep -Fc 'mod = RadialReach,' "${MAC_DEFAULT}" || true)
deck_old=$(ssh "${SSH_OPTIONS[@]}" "${DECK_HOST}" "grep -Fc 'mod = DeckHotbarTouch,' '${DECK_DEFAULT}' || true")
deck_new=$(ssh "${SSH_OPTIONS[@]}" "${DECK_HOST}" "grep -Fc 'mod = RadialReach,' '${DECK_DEFAULT}' || true")

if [[ "${mac_old} ${mac_new}" == "0 1" && "${deck_old} ${deck_new}" == "0 1" ]]; then
    echo '[RadialReach] Already active on Mac and Deck.'
    exit 0
fi
if [[ "${mac_old} ${mac_new}" != "1 0" || "${deck_old} ${deck_new}" != "1 0" ]]; then
    echo '[RadialReach] Expected exactly one old mod entry and no new entry on each device.' >&2
    exit 1
fi

stamp=$(date +%Y%m%d-%H%M%S)
mac_backup="${MAC_DEFAULT}.before-radial-reach-${stamp}"
deck_backup="${DECK_DEFAULT}.before-radial-reach-${stamp}"
cp "${MAC_DEFAULT}" "${mac_backup}"
ssh "${SSH_OPTIONS[@]}" "${DECK_HOST}" "cp '${DECK_DEFAULT}' '${deck_backup}'"

rollback() {
    cp "${mac_backup}" "${MAC_DEFAULT}"
    ssh "${SSH_OPTIONS[@]}" "${DECK_HOST}" "cp '${deck_backup}' '${DECK_DEFAULT}'" || true
}
trap rollback ERR

python3 - "${MAC_DEFAULT}" <<'PY'
from pathlib import Path
import sys
path = Path(sys.argv[1])
data = path.read_bytes()
old, new = b'mod = DeckHotbarTouch,', b'mod = RadialReach,'
if data.count(old) != 1 or new in data:
    raise SystemExit('Mac default.txt changed since preflight')
path.write_bytes(data.replace(old, new))
PY
ssh "${SSH_OPTIONS[@]}" "${DECK_HOST}" "sed -i 's/mod = DeckHotbarTouch,/mod = RadialReach,/' '${DECK_DEFAULT}'"
grep -Fq 'mod = RadialReach,' "${MAC_DEFAULT}"
ssh "${SSH_OPTIONS[@]}" "${DECK_HOST}" "grep -Fq 'mod = RadialReach,' '${DECK_DEFAULT}'"
trap - ERR
echo '[RadialReach] Enabled on Mac and Deck; DeckHotbarTouch disabled in both default.txt files.'
echo "[RadialReach] Backups: ${mac_backup} and ${deck_backup}"
echo '[RadialReach] Project Zomboid was not launched.'
