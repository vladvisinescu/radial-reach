#!/usr/bin/env python3
"""Migrate an explicit mod list or save tree to KnoxDeck, preserving backups."""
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

def latest_mod_list(root):
    lines = (root / 'latestSave.ini').read_text().splitlines()
    if len(lines) != 2 or any(not value or Path(value).name != value
            or value in {'.', '..'} or '\\' in value for value in lines):
        raise ValueError('Invalid latestSave.ini; refusing to guess a save')
    path = root / 'Saves' / lines[1] / lines[0] / 'mods.txt'
    if not path.is_file():
        raise ValueError(f'Latest save mod list missing: {path}')
    return path

def migrated(data, enable=False):
    entries = list(MOD_ENTRY.finditer(data))
    if len(entries) > 1:
        raise ValueError('Ambiguous legacy/current mod entries; no files changed')
    if entries:
        entry = entries[0]
        return data[:entry.start(2)] + b'KnoxDeck' + data[entry.end(2):]
    if not enable:
        return data
    blocks = list(re.finditer(rb'(?m)^[ \t]*mods[ \t]*\r?\n[ \t]*\{[ \t]*\r?\n', data))
    if len(blocks) != 1 or b'}' not in data[blocks[0].end():]:
        raise ValueError('Expected exactly one complete mods block before enabling KnoxDeck')
    newline = b'\r\n' if b'\r\n' in data else b'\n'
    offset = blocks[0].end()
    return data[:offset] + b'    mod = KnoxDeck,' + newline + data[offset:]

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('path', type=Path, help='Explicit mod-list file, save tree, or Zomboid root with --latest')
    parser.add_argument('--latest', action='store_true', help='Target only the save in this root\'s latestSave.ini')
    parser.add_argument('--enable', action='store_true', help='Add KnoxDeck when no legacy/current entry exists')
    parser.add_argument('--check', action='store_true', help='Validate and preview without writing')
    parser.add_argument('--require-stopped', action='store_true')
    args = parser.parse_args()
    if args.require_stopped:
        require_stopped()
    target = latest_mod_list(args.path) if args.latest else args.path
    if target.is_file():
        paths = [target]
    elif target.is_dir() and not args.enable:
        paths = sorted(target.rglob('mods.txt'))
    else:
        raise ValueError('Use an existing explicit mod-list file, or --latest; --enable cannot target every save')
    candidates = []
    for path in paths:
        if path.is_symlink():
            raise ValueError(f'Refusing a symlink mod list: {path}')
        data = path.read_bytes()
        updated = migrated(data, args.enable)
        if data != updated:
            candidates.append((path, data, updated))
    if args.check:
        for path, _, _ in candidates:
            print(f'[KnoxDeck] Would update {path}')
        print(f'[KnoxDeck] Validated {len(paths)} mod list(s); {len(candidates)} need migration.')
        return
    stamp = datetime.now().strftime('%Y%m%d-%H%M%S-%f')
    for path, data, updated in candidates:
        if path.read_bytes() != data:
            raise ValueError(f'Mod list changed during migration: {path}')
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
    print(f'[KnoxDeck] Migrated {len(candidates)} mod list(s).')

if __name__ == '__main__':
    try:
        main()
    except (OSError, ValueError) as error:
        raise SystemExit(str(error))
