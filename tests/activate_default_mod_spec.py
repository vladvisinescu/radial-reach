"""Default mod activation preserves unrelated settings and recoverable originals."""
from pathlib import Path
import runpy
import subprocess
import sys
import tempfile
from unittest.mock import patch

script = Path(sys.argv[1]) / 'scripts/activate-default-mod.py'
module = runpy.run_path(str(script))


def run(*args, ok=True):
    with patch.object(sys, 'argv', [str(script), *map(str, args)]):
        with patch.object(subprocess, 'check_output', return_value='123 steam Steam\n'):
            try:
                module['main']()
            except ValueError as error:
                assert not ok, str(error)
            else:
                assert ok, 'Expected activation to reject these arguments'


with tempfile.TemporaryDirectory() as directory:
    root = Path(directory)
    for legacy in ('DeckHotbarTouch', 'RadialReach'):
        profile = root / legacy
        profile.mkdir()
        default = profile / 'default.txt'
        original = (
            f'mods\r\n{{\r\n    mod = {legacy},\r\n    mod = RadialReachExtras,\r\n}}\r\nmaps\r\n{{\r\n}}\r\n'
        ).encode()
        default.write_bytes(original)
        run(default, '--check')
        assert default.read_bytes() == original and not list(profile.glob('*.before-knox-deck-*'))
        run(default)
        assert default.read_bytes() == original.replace(f'mod = {legacy},'.encode(), b'mod = KnoxDeck,')
        backups = list(profile.glob('default.txt.before-knox-deck-*'))
        assert len(backups) == 1 and backups[0].read_bytes() == original
        run(default)
        assert len(list(profile.glob('default.txt.before-knox-deck-*'))) == 1

    default = root / 'default.txt'
    original = b'mods\r\n{\r\n    mod = ZomBoy,\r\n}\r\nmaps\r\n{\r\n}\r\n'
    default.write_bytes(original)
    run(default)
    expected = original.replace(b'mods\r\n{\r\n', b'mods\r\n{\r\n    mod = KnoxDeck,\r\n')
    assert default.read_bytes() == expected

    conflict = b'mods\n{\n    mod = RadialReach,\n    mod = KnoxDeck,\n}\n'
    default.write_bytes(conflict)
    run(default, ok=False)
    assert default.read_bytes() == conflict and len(list(root.glob('default.txt.before-knox-deck-*'))) == 1

    save = root / 'Saves' / 'Sandbox' / 'example'
    save.mkdir(parents=True)
    mods = save / 'mods.txt'
    mods.write_bytes(original)
    run(mods, ok=False)
    run(root / 'Saves', ok=False)
    link = save / 'default.txt'
    link.symlink_to(mods)
    run(link, ok=False)
    assert mods.read_bytes() == original and not list(save.glob('*.before-knox-deck-*'))

    default.write_bytes(original)
    with patch.object(sys, 'argv', [str(script), str(default)]):
        with patch.object(subprocess, 'check_output', return_value='123 ProjectZomboid64.exe game\n'):
            try:
                module['main']()
            except ValueError as error:
                assert 'must be stopped' in str(error)
            else:
                raise AssertionError('Running game was accepted')
    assert default.read_bytes() == original and len(list(root.glob('default.txt.before-knox-deck-*'))) == 1

print('[KnoxDeck test] default mod scope, legacy IDs, backups, idempotence and stopped-game guard passed')
