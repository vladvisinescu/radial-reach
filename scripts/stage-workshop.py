#!/usr/bin/env python3
"""Build a local Workshop upload folder; never upload or launch the game."""

import argparse
import hashlib
from pathlib import Path
import shutil
import struct
import subprocess
import tempfile


MOD_ID = "RadialReach"
IGNORE = shutil.ignore_patterns(".DS_Store", "._*")


def reject_symlinks(path):
    if path.is_symlink() or any(p.is_symlink() for p in path.rglob("*")):
        raise ValueError(f"Refusing symlinks in {path}")


def checksums(path):
    return {
        str(p.relative_to(path)): hashlib.sha256(p.read_bytes()).hexdigest()
        for p in path.rglob("*")
        if p.is_file()
        and not any(part == ".DS_Store" or part.startswith("._")
                    for part in p.relative_to(path).parts)
    }


def check_preview(path):
    data = path.read_bytes()
    if (len(data) < 33 or data[:8] != b"\x89PNG\r\n\x1a\n"
            or data[12:16] != b"IHDR"
            or struct.unpack(">II", data[16:24]) != (256, 256)
            or len(data) > 1_000_000):
        raise ValueError("Workshop preview must be a 256x256 PNG under 1 MB")


def check_mod_id(path):
    ids = [line.strip() for line in path.read_text().splitlines()
           if line.strip().startswith("id=")]
    if ids != [f"id={MOD_ID}"]:
        raise ValueError(f"Expected only id={MOD_ID} in {path}")


def stage(root, destination):
    root = root.resolve()
    if destination.is_symlink():
        raise ValueError("The staging folder must not be a symlink")
    destination = destination.resolve()
    if (destination.name != MOD_ID or destination.parent.name != "Workshop"
            or destination == root or root in destination.parents
            or destination in root.parents):
        raise ValueError("Use a separate Workshop/RadialReach staging folder outside the checkout")

    payload = root / "42"
    assets = root / "workshop"
    reject_symlinks(payload)
    reject_symlinks(assets)
    check_mod_id(payload / "mod.info")
    check_preview(assets / "preview.png")
    if not (assets / "workshop.txt").is_file():
        raise ValueError("Missing workshop/workshop.txt template")

    existing = destination.exists()
    if existing:
        reject_symlinks(destination)
        # Do not replace another mod, an incomplete upload, or a multi-mod item.
        check_mod_id(destination / "Contents/mods" / MOD_ID / "42/mod.info")
        if not (destination / "workshop.txt").is_file():
            raise ValueError("Existing staging folder has no workshop.txt; refusing to lose its ID")
        for folder, expected in ((destination / "Contents", {"mods"}),
                                 (destination / "Contents/mods", {MOD_ID})):
            names = {p.name for p in folder.iterdir()
                     if p.name != ".DS_Store" and not p.name.startswith("._")}
            if names != expected:
                raise ValueError(f"Unexpected content in {folder}; refusing to replace it")

    destination.parent.mkdir(parents=True, exist_ok=True)
    workspace = Path(tempfile.mkdtemp(prefix=".radialreach-stage-", dir=destination.parent))
    previous = workspace / "previous"
    installed = False
    try:
        prepared = workspace / "next"
        if existing:
            shutil.copytree(destination, prepared, ignore=IGNORE)
            shutil.rmtree(prepared / "Contents")
        else:
            prepared.mkdir()
            shutil.copyfile(assets / "workshop.txt", prepared / "workshop.txt")

        mod = prepared / "Contents/mods" / MOD_ID
        shutil.copytree(payload, mod / "42", ignore=IGNORE, copy_function=shutil.copyfile)
        (mod / "common").mkdir()
        shutil.copyfile(assets / "preview.png", prepared / "preview.png")
        expected = checksums(payload)
        if checksums(mod / "42") != expected:
            raise ValueError("Staged payload checksum mismatch")

        # Preserve the live Workshop ID and listing edits byte-for-byte. Prepare
        # everything first, then swap directories with rollback on rename failure.
        if existing:
            destination.rename(previous)
        try:
            prepared.rename(destination)
            installed = True
        except OSError:
            if existing:
                try:
                    previous.rename(destination)
                except OSError as error:
                    raise OSError(f"Restore failed; original upload preserved at {previous}") from error
            raise
    finally:
        # A filesystem failure can prevent rollback too. Keep the original item
        # (especially its Workshop ID) recoverable rather than cleaning it away.
        if installed or not previous.exists():
            shutil.rmtree(workspace)

    return len(expected)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", nargs="?", type=Path,
                        default=Path.home() / "Zomboid/Workshop" / MOD_ID)
    args = parser.parse_args()
    root = Path(__file__).resolve().parent.parent
    subprocess.run([str(root / "scripts/validate.sh")], cwd=root, check=True)
    try:
        count = stage(root, args.destination)
    except (OSError, ValueError) as error:
        parser.exit(1, f"[RadialReach] {error}\n")
    print(f"[RadialReach] Staged {count} payload files; SHA-256 checksums match.")
    print(f"[RadialReach] Workshop folder: {args.destination.resolve()}")
    print("[RadialReach] Existing Workshop ID and listing edits preserved; nothing uploaded.")


if __name__ == "__main__":
    main()
