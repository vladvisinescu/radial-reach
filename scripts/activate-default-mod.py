#!/usr/bin/env python3
"""Enable KnoxDeck in an explicit default.txt, preserving a backup."""
import argparse
from datetime import datetime
import os
from pathlib import Path
import re
import shutil
import stat
import subprocess

MOD_ENTRY = re.compile(rb'(?m)^([ \t]*mod[ \t]*=[ \t]*)(DeckHotbarTouch|RadialReach|KnoxDeck)([ \t]*,[ \t]*\r?$)')

def require_stopped():
    processes = subprocess.check_output(['ps', '-eo', 'pid=,comm=,args='], text=True)
    for line in processes.splitlines():
        parts = line.split(None, 2)
        if len(parts) < 2:
            continue
        command = parts[1].rsplit('/', 1)[-1].lower()
        if (command.startswith('projectzomboid') or command == 'pz'
                or (command == 'java' and 'zombie.GameWindow' in line)
                or 'PZ Testing.app/' in parts[1]):
            raise ValueError('Project Zomboid must be stopped before changing mod lists')

def enabled_mod_list(data):
    entries = list(MOD_ENTRY.finditer(data))
    if len(entries) > 1:
        raise ValueError('Ambiguous legacy/current mod entries; no files changed')
    if entries:
        entry = entries[0]
        return data[:entry.start(2)] + b'KnoxDeck' + data[entry.end(2):]
    blocks = list(re.finditer(rb'(?m)^[ \t]*mods[ \t]*\r?\n[ \t]*\{[ \t]*\r?\n', data))
    if len(blocks) != 1 or b'}' not in data[blocks[0].end():]:
        raise ValueError('Expected exactly one complete mods block before enabling KnoxDeck')
    newline = b'\r\n' if b'\r\n' in data else b'\n'
    offset = blocks[0].end()
    return data[:offset] + b'    mod = KnoxDeck,' + newline + data[offset:]

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('path', type=Path, help='Path to the global Project Zomboid default.txt')
    parser.add_argument('--check', action='store_true', help='Validate and preview without writing')
    args = parser.parse_args()
    path = args.path
    if path.name != 'default.txt' or path.is_symlink() or not path.is_file():
        raise ValueError(f'Expected a regular default.txt file: {path}')
    require_stopped()

    data = path.read_bytes()
    updated = enabled_mod_list(data)
    if data == updated:
        print(f'[KnoxDeck] Already enabled in {path}')
        return
    if args.check:
        print(f'[KnoxDeck] Would update {path}')
        return

    stamp = datetime.now().strftime('%Y%m%d-%H%M%S-%f')
    if path.read_bytes() != data:
        raise ValueError(f'Mod list changed during activation: {path}')
    backup = path.with_name(f'{path.name}.before-knox-deck-{stamp}')
    temporary = path.with_name(f'{path.name}.knox-deck-tmp-{stamp}')
    if backup.exists() or temporary.exists():
        raise ValueError(f'Backup or temporary file already exists: {path}')
    shutil.copy2(path, backup)
    try:
        with temporary.open('xb') as output:
            output.write(updated)
            output.flush()
            os.fsync(output.fileno())
        temporary.chmod(stat.S_IMODE(path.stat().st_mode))
        temporary.replace(path)
    finally:
        if temporary.exists():
            temporary.unlink()
    print(f'[KnoxDeck] Updated {path}; backup {backup}')

if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError) as error:
        raise SystemExit(str(error))
