#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
LUA="${LUA_BIN:-/opt/homebrew/bin/lua}"
LUAC="${LUAC_BIN:-/opt/homebrew/bin/luac}"
count=0
while IFS= read -r -d '' file; do
    "${LUAC}" -p "${file}"
    count=$((count + 1))
done < <(find "${ROOT}/42" "${ROOT}/tests" -type f -name '*.lua' -print0)
echo "[RadialReach] Compiled ${count} Lua files."
for spec in "${ROOT}"/tests/*_spec.lua; do
    "${LUA}" -e 'unpack=table.unpack' "${spec}" "${ROOT}"
done
"${PYTHON_BIN:-python3}" "${ROOT}/tests/migrate_save_mods_spec.py" "${ROOT}"
"${PYTHON_BIN:-python3}" "${ROOT}/tests/stage_workshop_spec.py" "${ROOT}"
"${PYTHON_BIN:-python3}" "${ROOT}/tests/trackpad_layout_spec.py" "${ROOT}"
