#!/usr/bin/env python3
"""Derive a separate Steam Input template; never change the active layout."""

import argparse
from copy import deepcopy
from pathlib import Path
import re


TITLE = "Knox Deck Trackpad R2 v2"


def parse(text):
    # KeyValues allows repeated keys (notably group); preserve them and order.
    tokens = []
    pattern = re.compile(r'\s+|//[^\n]*|"(?:\\.|[^"\\])*"|[{}]')
    position = 0
    text = text.lstrip("\ufeff")
    for match in pattern.finditer(text):
        if match.start() != position:
            raise ValueError("Unsupported KeyValues syntax")
        position = match.end()
        token = match.group()
        if token.isspace() or token.startswith("//"):
            continue
        tokens.append(token)
    if position != len(text):
        raise ValueError("Incomplete KeyValues input")
    index = 0

    def string(token):
        if not token.startswith('"'):
            raise ValueError("Expected a quoted KeyValues string")
        return re.sub(r'\\(["\\])', r'\1', token[1:-1])

    def block(nested=False):
        nonlocal index
        pairs = []
        while index < len(tokens):
            token = tokens[index]
            index += 1
            if token == "}":
                if not nested:
                    raise ValueError("Unexpected closing brace")
                return pairs
            key = string(token)
            if index == len(tokens):
                raise ValueError("Missing KeyValues value")
            token = tokens[index]
            index += 1
            pairs.append((key, block(True) if token == "{" else string(token)))
        if nested:
            raise ValueError("Unclosed KeyValues block")
        return pairs

    return block()


def one(pairs, key):
    values = [value for name, value in pairs if name == key]
    if len(values) != 1:
        raise ValueError(f"Expected one {key}")
    return values[0]


def render(pairs, depth=0):
    def quote(value):
        return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'
    lines = []
    indent = "\t" * depth
    for key, value in pairs:
        if isinstance(value, list):
            lines.extend((indent + quote(key), indent + "{",
                          render(value, depth + 1).rstrip("\n"), indent + "}"))
        else:
            lines.append(indent + quote(key) + "\t\t" + quote(value))
    return "\n".join(lines) + "\n"


def prepare(document):
    result = deepcopy(document)
    mapping = one(result, "controller_mappings")
    if one(mapping, "version") != "3" or one(mapping, "controller_type") != "controller_neptune":
        raise ValueError("Expected a version 3 Steam Deck layout")
    groups = [value for key, value in mapping if key == "group"]
    group_id = str(max(int(one(group, "id")) for group in groups) + 1)
    changed = 0
    for key, preset in mapping:
        if key != "preset":
            continue
        bindings = one(preset, "group_source_bindings")
        active = [i for i, (_, value) in enumerate(bindings) if value == "left_trackpad active"]
        if len(active) != 1:
            raise ValueError("Expected one active left trackpad per preset")
        index = active[0]
        bindings[index] = (bindings[index][0], "left_trackpad inactive")
        bindings.append((group_id, "left_trackpad active"))
        changed += 1
    if not changed:
        raise ValueError("No controller presets found")
    mapping.append(("group", [
        ("id", group_id), ("mode", "joystick_move"),
        ("name", "Knox Deck left pad"),
        ("inputs", [("touch", [("activators", [("Full_Press", [
            ("bindings", [("binding", "key_press F13")]),
        ])])])]),
        ("settings", [("output_joystick", "1"), ("adaptive_centering", "0"),
                      ("deadzone_inner_radius", "0"), ("deadzone_outer_radius", "32767")]),
    ]))
    replacements = {
        "title": TITLE,
        "description": "Project Zomboid + Knox Deck only. Left pad touch opens; slide selects; R2 confirms; lift cancels. Pad click unbound. F13 contact marker; fixes the F8 map-editor collision.",
        "revision": "2",
    }
    remove = {"creator", "url", "progenitor", "export_type", "localization", "Timestamp"}
    mapping[:] = [(key, replacements.get(key, value)) for key, value in mapping if key not in remove]
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="Exported/current controller_neptune.vdf")
    parser.add_argument("destination", type=Path, help="Separate prototype template")
    args = parser.parse_args()
    if args.source.resolve() == args.destination.resolve():
        parser.error("Source and destination must differ")
    result = prepare(parse(args.source.read_text(encoding="utf-8-sig")))
    args.destination.parent.mkdir(parents=True, exist_ok=True)
    args.destination.write_text(render(result))
    print(f"Prepared {TITLE}: {args.destination}")


if __name__ == "__main__":
    main()
