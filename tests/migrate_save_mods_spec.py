"""Identity migration preserves unrelated mods, exact save scope and recoverable originals."""
from pathlib import Path
import runpy
import subprocess
import sys
import tempfile
from unittest.mock import patch

script = Path(sys.argv[1]) / 'scripts/migrate-save-mods.py'
module = runpy.run_path(str(script))
def run(*args, ok=True):
    result = subprocess.run([sys.executable, str(script), *map(str,args)], capture_output=True, text=True)
    assert (result.returncode == 0) == ok, result.stdout + result.stderr
    return result

with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    saves = root / 'Saves'
    for legacy in ('DeckHotbarTouch','RadialReach'):
        save = saves / 'Sandbox' / legacy
        save.mkdir(parents=True)
        mods = save / 'mods.txt'
        original = ('mods\r\n{\r\n    mod = '+legacy+',\r\n    mod = ZomBoy,\r\n}\r\nmaps\r\n{\r\n}\r\n').encode()
        mods.write_bytes(original)
        run(mods, '--check')
        assert mods.read_bytes() == original and not list(save.glob('*.before-knox-deck-*'))
        run(mods)
        assert mods.read_bytes() == original.replace(legacy.encode(), b'KnoxDeck')
        backups = list(save.glob('mods.txt.before-knox-deck-*'))
        assert len(backups) == 1 and backups[0].read_bytes() == original
        run(mods)
        assert len(list(save.glob('mods.txt.before-knox-deck-*'))) == 1
    # A latest-save request uses the marker, even if another save's list was touched later.
    latest = saves / 'Sandbox' / 'selected'
    latest.mkdir()
    mods = latest / 'mods.txt'
    original = b'mods\n{\n    mod = RadialReach,\n    mod = RadialReachExtras,\n}\nmaps\n{\n}\n'
    mods.write_bytes(original)
    untouched = saves / 'Sandbox' / 'not-selected'
    untouched.mkdir()
    other = untouched / 'mods.txt'
    other.write_bytes(original)
    (root / 'latestSave.ini').write_bytes(b'selected\r\nSandbox\r\n')
    run(root, '--latest', '--enable')
    assert mods.read_bytes() == original.replace(b'mod = RadialReach,', b'mod = KnoxDeck,')
    assert other.read_bytes() == original and not list(untouched.glob('*.before-knox-deck-*'))
    # Explicit enable adds the ID only inside the mods block and is idempotent.
    default = root / 'default.txt'
    original = b'mods\r\n{\r\n    mod = ZomBoy,\r\n}\r\nmaps\r\n{\r\n}\r\n'
    default.write_bytes(original)
    run(default, '--enable')
    expected = original.replace(b'mods\r\n{\r\n', b'mods\r\n{\r\n    mod = KnoxDeck,\r\n')
    assert default.read_bytes() == expected
    run(default, '--enable')
    assert default.read_bytes() == expected and len(list(root.glob('default.txt.before-knox-deck-*'))) == 1
    run(saves, '--enable', ok=False)
    # Ambiguous IDs refuse the whole scan before any candidate is written.
    a = saves / 'Sandbox' / 'aaa-pending'
    a.mkdir()
    pending = a / 'mods.txt'
    pending.write_bytes(original.replace(b'ZomBoy', b'RadialReach'))
    conflict = saves / 'Sandbox' / 'zzz-conflict'
    conflict.mkdir()
    bad = conflict / 'mods.txt'
    bad_data = b'mods\n{\n    mod = RadialReach,\n    mod = KnoxDeck,\n}\n'
    bad.write_bytes(bad_data)
    before = pending.read_bytes()
    run(saves, ok=False)
    assert bad.read_bytes() == bad_data and pending.read_bytes() == before
    assert not list(a.glob('*.before-knox-deck-*'))
    (root / 'latestSave.ini').write_text('../escape\nSandbox\n')
    run(root, '--latest', ok=False)
    link = root / 'linked.txt'
    link.symlink_to(default)
    run(link, ok=False)
    # A running game blocks writes; Steam itself is allowed to remain open.
    with patch.dict(module['require_stopped'].__globals__, subprocess=module['subprocess']):
        with patch.object(module['subprocess'], 'check_output', return_value='123 ProjectZomboid64.exe game\n'):
            try:
                module['require_stopped']()
            except ValueError:
                pass
            else:
                raise AssertionError('Running game was accepted')
        with patch.object(module['subprocess'], 'check_output', return_value='123 steam Steam\n'):
            module['require_stopped']()
print('[KnoxDeck test] legacy IDs, exact latest-save scope, backups, idempotence and stopped-game guard passed')
