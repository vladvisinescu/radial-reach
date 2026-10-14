#!/usr/bin/env python3
"""Replace the old mod ID in save-specific mods.txt files, with byte-for-byte backups."""

import os
from pathlib import Path
import shutil
import stat
import sys
from datetime import datetime


def main() -> None:
    saves = Path(sys.argv[1])
    if not saves.is_dir():
        raise SystemExit(f"Save directory missing: {saves}")

    old = b"mod = DeckHotbarTouch,"
    new = b"mod = RadialReach,"
    candidates = []
    for path in sorted(saves.rglob("mods.txt")):
        data = path.read_bytes()
        if old not in data:
            continue
        if data.count(old) != 1 or new in data:
            raise SystemExit(f"Ambiguous mod list; no files changed: {path}")
        candidates.append((path, data))

    stamp = datetime.now().strftime("%Y%m%d-%H%M%S")
    for path, data in candidates:
        if path.read_bytes() != data:
            raise SystemExit(f"Mod list changed during migration: {path}")
        backup = path.with_name(f"mods.txt.before-radial-reach-{stamp}")
        temporary = path.with_name("mods.txt.radial-reach-tmp")
        if backup.exists() or temporary.exists():
            raise SystemExit(f"Backup or temporary file already exists: {path}")
        shutil.copy2(path, backup)
        with temporary.open("xb") as output:
            output.write(data.replace(old, new))
            output.flush()
            os.fsync(output.fileno())
        temporary.chmod(stat.S_IMODE(path.stat().st_mode))
        temporary.replace(path)
        print(f"[RadialReach] Migrated {path}; backup {backup}")

    print(f"[RadialReach] Migrated {len(candidates)} save mod list(s) under {saves}.")


if __name__ == "__main__":
    main()
