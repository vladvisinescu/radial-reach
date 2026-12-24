"""Packaging must preserve an uploaded item's identity and exclude development files."""

from pathlib import Path
import runpy
import shutil
import sys
import tempfile
from unittest.mock import patch


root = Path(sys.argv[1]).resolve()
stage_module = runpy.run_path(str(root / "scripts/stage-workshop.py"))
stage = stage_module["stage"]
checksums = stage_module["checksums"]


def refused(source, destination):
    try:
        stage(source, destination)
    except (OSError, ValueError):
        return
    raise AssertionError("Unsafe staging unexpectedly succeeded")


with tempfile.TemporaryDirectory() as directory:
    base = Path(directory)
    source = base / "source"
    shutil.copytree(root / "42", source / "42")
    shutil.copytree(root / "workshop", source / "workshop")
    (source / "tests").mkdir()
    (source / "tests/private.txt").write_text("not for distribution")
    (source / "42/.DS_Store").write_text("finder metadata")
    (source / "42/._mod.info").write_text("resource fork")
    destination = base / "Workshop/KnoxDeck"

    stage(source, destination)
    # A new item has no Steam ID yet. Missing or unknown visibility defaults
    # to public in the Build 42 uploader, so require exactly one private value.
    listing = (destination / "workshop.txt").read_text().splitlines()
    assert [line for line in listing if line.startswith("visibility=")] == ["visibility=private"]
    assert not any(line.startswith("id=") for line in listing)
    assert "title=Knox Deck [B42]" in listing
    assert (destination / "preview.png").read_bytes() == (source / "workshop/preview.png").read_bytes()
    mod = destination / "Contents/mods/KnoxDeck"
    assert checksums(mod / "42") == checksums(source / "42")
    assert (mod / "common").is_dir() and not list((mod / "common").iterdir())
    assert {p.name for p in mod.iterdir()} == {"42", "common"}
    assert not (mod / "42/.DS_Store").exists()
    assert not (mod / "42/._mod.info").exists()

    # A later build refreshes code, removes deleted files, and keeps the Steam ID
    # and all uploader edits, including CRLFs, title and visibility.
    metadata = b"version=1\r\nid=1234567890\r\ntitle=Edited title\r\nvisibility=unlisted\r\n"
    (destination / "workshop.txt").write_bytes(metadata)
    (destination / "notes.txt").write_text("keep my upload notes")
    (mod / "42/obsolete.lua").write_text("old payload")
    (source / "42/media/new.lua").write_text("-- next release\n")
    stage(source, destination)
    assert (destination / "workshop.txt").read_bytes() == metadata
    assert (destination / "notes.txt").read_text() == "keep my upload notes"
    assert not (mod / "42/obsolete.lua").exists()
    assert checksums(mod / "42") == checksums(source / "42")

    original = checksums(destination)
    preview = source / "workshop/preview.png"
    image = preview.read_bytes()
    preview.write_bytes(b"broken image")
    refused(source, destination)
    assert checksums(destination) == original
    preview.write_bytes(image)

    # Fail during the swap: the complete previous upload must be restored.
    rename = Path.rename

    def fail_install(path, target):
        if path.name == "next":
            raise OSError("simulated rename failure")
        return rename(path, target)

    with patch.object(Path, "rename", fail_install):
        refused(source, destination)
    assert checksums(destination) == original

    refused(source, source)
    refused(source, source / "Workshop/KnoxDeck")
    refused(source, base / "Workshop/DeckHotbarTouch")
    (source / "42/link").symlink_to(source / "tests/private.txt")
    refused(source, destination)
    assert checksums(destination) == original
    (source / "42/link").unlink()

    (destination / "Contents/mods/AnotherMod").mkdir()
    refused(source, destination)
    assert (destination / "Contents/mods/AnotherMod").is_dir()
    (destination / "Contents/mods/AnotherMod").rmdir()
    (destination / "workshop.txt").unlink()
    refused(source, destination)
    assert not (destination / "workshop.txt").exists()

    (destination / "workshop.txt").write_bytes(metadata)

    def fail_install_and_restore(path, target):
        if path.name in {"next", "previous"}:
            raise OSError("simulated filesystem failure")
        return rename(path, target)

    with patch.object(Path, "rename", fail_install_and_restore):
        refused(source, destination)
    recovery = list(destination.parent.glob(".radialreach-stage-*/previous"))
    assert len(recovery) == 1 and checksums(recovery[0]) == original
    assert (recovery[0] / "workshop.txt").read_bytes() == metadata

print("[RadialReach test] Workshop layout, ID preservation, checksums and rollback passed")
