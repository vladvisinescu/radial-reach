"""The save migration must preserve unrelated mods and line endings."""

from pathlib import Path
import subprocess
import sys
import tempfile


script = Path(sys.argv[1]) / "scripts/migrate-save-mods.py"
with tempfile.TemporaryDirectory() as directory:
    saves = Path(directory) / "Saves"
    save = saves / "Sandbox" / "test"
    save.mkdir(parents=True)
    mods = save / "mods.txt"
    original = b"mods\r\n{\r\n    mod = DeckHotbarTouch,\r\n    mod = ZomBoy,\r\n}\r\n"
    mods.write_bytes(original)

    subprocess.run([sys.executable, str(script), str(saves)], check=True, capture_output=True)
    assert mods.read_bytes() == original.replace(b"DeckHotbarTouch", b"RadialReach")
    backups = list(save.glob("mods.txt.before-radial-reach-*"))
    assert len(backups) == 1 and backups[0].read_bytes() == original

    subprocess.run([sys.executable, str(script), str(saves)], check=True, capture_output=True)
    assert len(list(save.glob("mods.txt.before-radial-reach-*"))) == 1

    ambiguous = saves / "Sandbox" / "ambiguous"
    ambiguous.mkdir()
    conflict = ambiguous / "mods.txt"
    conflict.write_bytes(b"mod = DeckHotbarTouch,\nmod = RadialReach,\n")
    result = subprocess.run([sys.executable, str(script), str(saves)], capture_output=True)
    assert result.returncode != 0
    assert conflict.read_bytes() == b"mod = DeckHotbarTouch,\nmod = RadialReach,\n"

print("[RadialReach test] backed-up save mod migration passed")
