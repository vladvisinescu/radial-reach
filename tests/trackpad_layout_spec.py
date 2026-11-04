"""Check input-layout preservation and the R2-only touch contract offline."""

from copy import deepcopy
from pathlib import Path
import runpy
import sys

root = Path(sys.argv[1]).resolve()
module = runpy.run_path(str(root / "scripts/prepare-trackpad-layout.py"))
parse, one, render, prepare = (module[name] for name in ("parse", "one", "render", "prepare"))
source = parse((root / "steam-input/knox-deck-trackpad-r2.vdf").read_text())
assert parse(render(source)) == source, "VDF must round-trip repeated groups and bindings"
mapping = one(source, "controller_mappings")
groups = {one(value, "id"): value for key, value in mapping if key == "group"}
for key, preset in mapping:
    if key != "preset":
        continue
    bindings = one(preset, "group_source_bindings")
    active = [groups[key] for key, value in bindings if value == "left_trackpad active"]
    assert len(active) == 1
    group = active[0]
    assert one(group, "mode") == "joystick_move"
    settings = dict(one(group, "settings"))
    assert settings["output_joystick"] == "1" and settings["adaptive_centering"] == "0"
    inputs = one(group, "inputs")
    assert [key for key, _ in inputs] == ["touch"], "pad click/edge/release must have no binding"
    touch = one(one(inputs, "touch"), "activators")
    # Build 42 WorldMapEditor:onKeyPress handles F8 independently of keyBinding.lua.
    # A held contact marker must never be a native editor toggle.
    assert "key_press F8" not in render(touch), "Touch must not toggle the native white map-editor screen"
    # The Deck's Steam controller.txt rejected this exact command on 2026-11-05.
    assert "key_press F13" not in render(touch), "Steam rejected F13, leaving only combat-stance stick input"
    assert touch == [("Full_Press", [("bindings", [("binding", "key_press SCROLL_LOCK")])])]

# Deriving from an existing layout must preserve every original input group,
# every non-left-pad preset binding, and the caller's original document.
before = deepcopy(source)
result = prepare(source)
assert source == before
updated = one(result, "controller_mappings")
assert [v for k, v in updated if k == "group"][:-1] == [v for k, v in mapping if k == "group"]
old_presets = [v for k, v in mapping if k == "preset"]
new_presets = [v for k, v in updated if k == "preset"]
for old, new in zip(old_presets, new_presets):
    def non_pad(preset):
        return [(k, v) for k, v in one(preset, "group_source_bindings")
                if not v.startswith("left_trackpad ")]
    assert non_pad(old) == non_pad(new), "physical sticks, right pad and buttons must remain unchanged"

for malformed in ('"key" {', '"key" "value" }', '"key" bare', '"key"'):
    try:
        parse(malformed)
    except ValueError:
        pass
    else:
        raise AssertionError("Malformed VDF accepted")
assert not any(k in {"creator", "url", "progenitor"} for k, _ in mapping)
print("[KnoxDeck test] Steam Input template, R2-only bindings, VDF round trip and other-control preservation passed")
