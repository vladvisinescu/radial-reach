# Steam Deck trackpad prototype — COD-228

The **Knox Deck Trackpad R2 v3** template is derived from the Deck's existing
**Console Control** layout on 2026-11-04. It preserves the physical sticks,
triggers, face buttons, rear buttons and right trackpad. Only the active left
trackpad mapping changes. The old layout remains available.

## Use it

1. In Project Zomboid's Steam controller settings, select the layout name, open
   **Templates**, select **Knox Deck Trackpad R2 v3**, and apply it. If the installed
   file is not listed yet, Steam may need a restart; this task does not restart it.
2. Keep **Knox Deck → Left trackpad prototype (Steam Deck)** enabled. It defaults
   on for Deck. Load the game normally; the prototype never launches it for you.
3. Touch the left pad to open, then slide to highlight. **Only R2 confirms** an
   item/action or enters a submenu. Each submenu needs another R2 pull.
4. At the pad center, R2 confirms the displayed primary suggestion, when present.
   B/L1 goes back, R1 switches sidebar wheels when enabled. Lift cancels at any
   depth. Pad click, A, Y and X do not confirm in a touch-opened wheel.

Touch maps to held **Scroll Lock**; position maps to an absolute virtual **right stick**.
There is no pad-click binding, release command, toggle, turbo or extra Steam
radial overlay. Reserve Scroll Lock for this layout and check any personal/mod key bindings. Keep the
physical right stick neutral while using the pad: both sources share one virtual
axis pair, so the mod cannot distinguish them.

The new adapter runs only on Steam Deck and opens only with free gameplay focus,
an assigned controller, no pause, no placement cursor and no native radial.
Blocked touches need a fresh lift/touch after returning to gameplay. Existing
D-pad and desktop mouse sessions retain their controls.

The installation places a separate file at
`/home/deck/.local/share/Steam/controller_base/templates/controller_neptune_knox_deck_trackpad_r2_v3.vdf`.
It does not select the template or change cloud layout/configset files. To revert,
select **Console Control** again. Disabling the mod option alone does not undo
Steam Input's virtual-stick mapping.

## F8 map-editor fix — 2026-11-05

The first template used F8 because it had no default entry in `keyBinding.lua`.
Build 42 also handles it as a hard-coded world-map editor shortcut, independently
of that list. This caused the white Data Files/Bounds/Style editor to toggle on
each touch in the user's test. The actual installed
`ISUI/Maps/Editor/WorldMapEditor.lua:onKeyPress` explicitly consumes F8 and closes
the editor; replaying the old template marker through that handler reproduced
the collision offline. Steam's controller log confirmed the old template was
selected, and the PZ log recorded repeated `WorldMapEditorState` transitions.

Version 2 used F13, which the installed keyboard API defines and which has no
binding in the inspected vanilla Lua. The old shipped template file is also
updated to the corrected content, but Steam may keep its loaded layout cached.
That version was superseded by v3 below. No native editor handlers or debug
settings were changed.

## Automatic opening fix — 2026-11-05

The next Deck test showed that pad selection worked after opening the wheel
manually, but touching with it closed entered combat stance. The actual Steam
`logs/controller.txt` recorded:

> Failed to create digital binding 'key_press F13' for 108600

The virtual right stick was working, but Steam rejected the separate touch
signal, so the adapter had no contact event to open the wheel. Defining a key in
PZ's API does not establish that Steam Input can emit it. The selected template,
deployed F13 adapter and enabled mod option were verified separately.

Version 3 uses Steam's `SCROLL_LOCK` token and PZ's `Keyboard.KEY_SCROLL` (70,
mapped to GLFW Scroll Lock/281). The token exists in the installed Steam client;
the inspected vanilla Lua and native `IngameState`, `GameWindow` and `UIManager`
input paths do not assign a Scroll Lock shortcut. Native F7 was also checked and
rejected because it opens other debug editors.

Contact now opens through `OnKeyStartPressed`, in the keyboard-event phase
before game-state/player input, so it takes controller focus before the virtual
stick can aim. `OnKeyPressed` handles release; tick polling remains as a fallback
for UI-consumed releases and lifetime checks. There is no axis-based auto-opening:
moving the physical right stick by itself must retain normal aiming.

Regressions first failed on the rejected F13 command and on opening without a
game tick. They now verify a closed wheel opens directly on contact, with only
R2 confirmation, no F8/F13 contact fallback, and existing release/focus guards.
**Exit PZ normally, apply Knox Deck Trackpad R2 v3, then relaunch to retest.**
Steam's live acceptance of the new command and real Deck timing/aim behavior
still require that retest; host checks cannot establish hardware acceptance.

## Small manual acceptance check

Use one existing disposable save at 1280×800:

- With the wheel fully closed, stand still and touch near the center and each
  pad edge. It must open immediately without a D-pad press or combat stance.
  Release and touch repeatedly. Move the physical right stick alone afterward:
  ordinary aiming must still work without opening a wheel.
- Touch near the center and near each pad edge. The wheel opens and highlights
  without requiring a center detour. Slide through the sectors; pad click and
  A/Y/X must execute nothing. Highlight an unavailable sector and press R2:
  neither the sector nor a center suggestion should execute.
- Select a menu, pull R2 once, keep holding R2: it enters only one level. Release
  and pull again to confirm the child. Test B back, then lift from a submenu:
  the wheel must close without executing. Try the primary center suggestion.
- Confirm an item with R2 while still touching: it acts once and does not reopen.
  Release R2, lift and touch again. Cancel with B, and check the same fresh-touch
  requirement. Confirm that R2 does not leak into an attack or vehicle throttle.
- Open inventory/pause or place an object, then touch: no wheel should steal
  focus. Check a Steam overlay interruption and return. Verify normal movement,
  aiming and the original D-pad wheel afterward, plus the seated Vehicle page.

Offline input tests and payload checksums cannot establish real Deck event
ordering, analog calibration, Steam template discovery or game acceptance.

## Rebuild from a newer layout

`python3 scripts/prepare-trackpad-layout.py <controller_neptune.vdf> <separate-output.vdf>`

The builder retains repeated KeyValues groups, changes only left-pad preset
bindings, adds one joystick/touch group and removes inherited cloud identity.
It never edits or selects the source layout. `scripts/validate.sh` checks the
generated template and other-control preservation.

Primary syntax references: Valve's installed `controller_base/templates/gamepad_joystick.vdf`
uses right-stick output selector `1` and `adaptive_centering=0` for fixed-center
input; `controller_base/basicui_neptune.vdf` uses a `touch` input with a
`Full_Press` activator in `joystick_move` mode. See also the
[Valve input modes](https://partner.steamgames.com/doc/features/steam_controller/input_source_modes)
and [research note](../docs/research/steam-deck-trackpad-valve-findings.md).
