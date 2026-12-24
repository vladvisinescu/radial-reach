#!/usr/bin/env bash
# Shared by sync and activation. The regular Steam game uses Workshop item 3862454272.
DECK_HOST="${RADIALREACH_DECK_HOST:-steamdeck}"
DECK_INSTANCE="/home/deck/PZ-Instances/LivingWorld-42.23"
DECK_MODS="${DECK_INSTANCE}/UserHome/Zomboid/mods"
DECK_MOD="${DECK_MODS}/RadialReach"
DECK_DEFAULT="${DECK_MODS}/default.txt"
SSH_OPTIONS=(-o BatchMode=yes -o ConnectTimeout=10)

check_deck_preview() {
    # Validate the actual destination before rsync --delete or a default.txt edit.
    ssh "${SSH_OPTIONS[@]}" "${DECK_HOST}" bash -s -- "${DECK_INSTANCE}" "${DECK_MOD}/42" "${DECK_DEFAULT}" <<'REMOTE'
set -eu
if ! test -f "$1/launch-living-world" || ! test -f "$3" || test -L "$3" ||
   ! test "$(cd "$2" && pwd -P)" = "$2" || test -L "$2/mod.info" ||
   ! grep -Fqx 'id=KnoxDeck' "$2/mod.info"; then
    echo "[KnoxDeck] Expected the existing Living World preview at $2. No Deck files changed." >&2
    exit 1
fi
REMOTE
}
