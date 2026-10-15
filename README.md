# Radial Reach — COD-24 prototype

A separate Project Zomboid Build 42 mod. This is the renamed successor to
DeckHotbarTouch, with the new mod ID `RadialReach`. Saved vanilla hotbar slot
assignments remain the source of equipment shortcuts. Zom-Boy is not required
or modified. Install and enable only one of these two mod IDs at a time.

Tracked work: [COD-24](https://piurel.atlassian.net/browse/COD-24).

## Current prototype

- A subtle Gruvbox green dot before a loot-row name means you carry that exact full type.
  The index covers main inventory, equipped items, worn bags and nested carried
  bags. World storage is excluded. Names, sorting, selection and item data stay
  unchanged.
- The vanilla hotbar follows the game's normal visibility rules by default.
  **Options → Mods → Radial Reach → Hide vanilla hotbar** hides its panel during
  play when enabled; turning it off restores normal visibility. Saved slot
  assignments and number-key shortcuts still use
  the native slot action. Selecting a radial hotbar item directly performs the
  same action as clicking its vanilla slot, including toggling an attached
  flashlight without equipping it.
  Actual equip eligibility is checked when the user confirms, so opening while
  a timed action finishes does not leave its shortcut permanently disabled.
- Equipping a tool or weapon that is not assigned to the hotbar remembers that
  item as one **Recent** sector. It stays available after unequipping while the
  exact item remains carried, and selecting it uses the game's native timed
  equip or unequip action. Hotbar assignments are untouched. With at least two
  attached weapons, Recent appears between the first two weapons in the
  counterclockwise group; those three each take one third of the first two
  weapons' original combined space. With fewer weapons, Recent shares the
  first two visible sectors as before. Other sectors keep their angles.
  Dropping or otherwise losing the exact item removes Recent and restores the
  original layout on the next open.
- A custom transient radial gives each numbered hotbar slot its own sector.
  Attached items with Build 42's `Weapon` display category start at the top
  and run counterclockwise in saved slot order. `ToolWeapon` items, including
  hammers and screwdrivers, stay on the right in the clockwise area. Other
  attached items, empty slots, Food, Nearby actions and Vehicle keep their
  relative clockwise order.
  Further mod-added slots also get direct sectors.
  A second weapon from Plysken Attachments Reborn therefore appears directly,
  without a More weapons menu. Removing an item leaves its empty slot visible
  in the nonweapon area. Empty sectors show faint slot names; unavailable Food,
  Actions and Vehicle sectors show faint purpose
  labels. These sectors remain very dim and cannot be highlighted. Sector fills,
  icons and labels use muted colors, with the selected sector kept clearer.
  A small cream diamond near the inner rim marks a hotbar item held in either
  hand. A faint orange arc just outside the sector's full outer edge flags low loaded ammo
  (25% or less, including a chambered round), low drainable or radio charge
  (20% or less), or low weapon condition (25% or less). The two marks can appear
  together and update while the wheel is open.
  When a hotbar item is selected, the center shows
  ammo count (including a chambered round), condition, or a relevant charge,
  contents, or radio battery level. The center uses a near-black disk with a
  six-pixel faint green ring and a plain item name. Status rows use the
  native small font with muted labels and brighter, right-aligned values.
  Text rows follow the
  inner curve with padding. The wheel uses Gruvbox charcoal surfaces, warm
  cream text and green/orange accents from the
  [Gruvbox dark palette](https://github.com/morhetz/gruvbox/blob/master/colors/gruvbox.vim).
  After five seconds without pointer or right-stick movement or a menu action,
  the wheel fades out over 0.7 seconds and closes. Moving the pointer or right
  stick during the fade brings it back to full opacity.
  The center shows selected-sector details while an active sector is selected.
  At neutral, it shows a suggested action when one is available; otherwise it
  disappears.

![Example showing the weapon, Recent, other attachment, Food, Nearby actions, Vehicle, empty slot and center areas](docs/radial-areas.png)

- When enabled, Nearby actions reserves the sector centered at the bottom of
  the wheel. Food and Vehicle sit beside it when enabled. Empty hotbar sectors
  move around those anchors as attached items change. Choose a food
  item to eat one full portion immediately through the native timed action,
  including opening recipes, masks and normal restrictions. A small, muted list icon
  opens vanilla's nearby-object actions inside the radial, including nested and
  mod-added actions.
  Vehicle opens the choices from Build 42's native vehicle radial inside this
  wheel, including disabled choices. Vehicle targets and choices are rebuilt
  before dispatch. Disabled options remain disabled; targets and options are
  rechecked on confirm. While seated, Vehicle remains available and the on-foot
  shortcuts are dimmed.
- The game's **Options → Mods → Radial Reach** page has separate switches for
  the Food, Nearby actions and Vehicle sectors. All three are on by default.
  Turning one off removes its sector, so the remaining sectors expand evenly
  around the ring. Changes take effect when the wheel is next opened, without
  restarting the game. These client Mod Options are separate from sandbox
  settings and are saved independently on the Mac and Deck. The hotbar switch
  is off by default and takes effect during play.
- A compact side readout follows the character. Facing screen-right puts it on
  the left with right-aligned values; facing screen-left moves it right and
  left-aligns the values. It fades out and back in over about 90 ms when it
  changes sides. Text, icons and the sleep bar keep their size and spacing;
  rows stay vertically aligned instead of tracing the character's outline.
  During mouse aiming on desktop, the whole readout instead sits to the right
  of the aiming cursor, normally 80 pixels away, with left-aligned values. It
  uses a smaller native font with compact vertical spacing, except for a larger
  ammo count, and follows the cursor without changing sides. Near the right
  screen edge it moves closer to the cursor, then hides if it cannot fit on
  the right. Cursor placement is disabled on Steam Deck, consoles and
  controller play;
  those keep the player-relative readout while aiming. Aiming keeps ordinary
  rows visible regardless of stillness and skips the facing-side fade.
  Gruvbox cream text and colored icons share rows sized from the active font, with icon centers
  aligned to the visible glyphs. Normal player-relative rows keep a five-pixel
  icon-to-value gap; mouse-aim rows keep their existing spacing. A small dark
  shadow aids readability; there is no panel fill or accent edge behind them.
  Status text uses 60% opacity beside the player and while mouse aiming.
  It shows only applicable values: equipped weapon ammo (including a chambered
  round), a jam, select-fire mode, weapon condition below 90, charge on an
  active hand-held light, player health below 90, bleeding count, endurance
  below 30, hunger or thirst above 50, a sleep bar at the two highest native
  Tired levels, and a positive recent Zom-Boy radar
  contact count. Values are short and have small icons but no percent signs;
  the zombie count uses a tiny head silhouette.
  When the character stops moving outside aiming, including to read, eat or sit, ordinary rows
  remain for 20 seconds by default, then fade out over 3 seconds. A live Mod
  Option shortens the delay to 5 seconds. Critical rows stay fully visible
  throughout the fade and afterward: an empty or nearly empty equipped gun
  (15% or less), a jam, health at 30 or below, two or more bleeding parts or a
  neck bleed, a bite, bullet wound, deep wound or fracture, or a zombie
  currently targeting the player. Low item condition alone cannot keep the
  readout visible after the fade.
  The targeting warning checks the native last attacker and spotted list for a
  current target; it does not run a separate zombie scan. Serious wounds and
  targeting warnings have their own live Mod Options.
  The sleep bar fills toward maximum fatigue, mirrors its fill direction
  when the readout changes sides, and uses a small endpoint instead of a
  background track.
  The radar integration reads only Zom-Boy's published count and works when
  Zom-Boy is absent. The panel does not take mouse input and hides during the
  wheel, pause, death, or vehicle use. A master switch and separate switches
  for every indicator live in Mod Options; changes apply while playing.
- At the root, the center suggests one action when there is an eligible target: turn off/on
  a nearby powered oven, pry a locked door with optional ST Additions - Pry Open,
  attach/detach a trailer, enter a nearby car, or turn on an equipped portable
  light outdoors in darkness. A locked vehicle door may also offer the Pry Open
  action. Suggestions are gathered when the wheel opens and rechecked on Y;
  if none qualifies, the center stays empty. The optional mod is never required.

Controller input:

1. Hold D-pad left to open. Release without moving the right stick to dismiss.
2. Select a root-level hotbar item with the **right stick**, then release D-pad
   left to use it immediately. A stick already held when the wheel opens must
   return to center before it can select anything.
3. Selecting a menu sector keeps the wheel open on D-pad release. Press R2 to
   enter the menu or confirm a highlighted item inside it. A and R1 also
   confirm highlighted sectors. Y (or the console's equivalent face button)
   uses an available suggested action, including with the stick at neutral.
4. B returns one level, or closes at the root. X cancels at any depth.
5. Recenter the right stick after entering or leaving a submenu before selecting
   again. Moving the left stick closes the wheel and restores movement. Start
   and Back continue to their normal game behavior.

Mac keyboard/mouse input:

1. Press **V** to open or close the same wheel on foot or in a vehicle. Shift+V
   passes through to the native handler.
2. Hover a sector to select; **left-click** equips/puts away a hotbar item directly
   or enters a highlighted menu.
   Clicks act on button press, matching the vanilla radial. Hovering, mouse
   release and releasing V execute nothing.
   Press **Y** while the wheel is open to use an available suggested action.
   Clicking the center does nothing.
3. **Right-click** returns one level, closing at the root.
4. A click outside the ring closes the wheel at any depth. **Escape** also
   closes it at any depth.

R1/R2 bindings remain prototype controls for Deck testing.
The left stick never selects radial entries. Keyboard/mouse inventory, hotbar
keys and native menus keep their normal behavior outside this wheel.

## Development and testing

Development source lives in `~/Zomboid/mods/RadialReach` on the Mac. Validate
with `./scripts/validate.sh`, using Homebrew Lua/luac (or `LUA_BIN` and
`LUAC_BIN` in CI) and the Lua 5.1 `unpack` alias. GitHub Actions runs the same
checks on pushes and pull requests. Then run `./scripts/sync-previews.sh`. It
syncs only the `42/` payload and verifies checksum parity on the Mac and Deck.
The Deck copy lives in the active internal Steam-library Proton prefix for app
108600. On first migration, run `./scripts/activate-previews.sh` and
`./scripts/migrate-save-mods.sh` with the game stopped. They back up both
`default.txt` files and each affected save's `mods.txt`, replacing only the old
mod ID. None of these scripts launches the game. Keep the old checkout as a
rollback copy.

Unit/integration checks cover nested inventory, exact types, cache reuse and
invalidation, latch/release, submenu back/cancel, missing items, native dispatch,
vehicle radial capture and target revalidation, center suggestions, focus restoration, controller
vanilla hotbar coexistence, render-only loot dots and 1280×800 geometry. Kahlua, mod
compatibility, controller feel and visuals require in-game testing. In this
session the user tests on the Mac; confirm Deck checksum parity before testing
there.

The inventory index is rebuilt on UI/container changes and, while requested by
visible loot UI, at most once per second as a fallback for changes with no Lua
event. No idle tick scanner is installed. Radial inventory/target context is
gathered on opening or explicit confirmation. Geometry is cached per menu page;
the ring uses approximately 48 polygon draws and the center uses 128, only while open.

## Prototype boundary

Dedicated bandaging, wound disinfection, dismantling, water, fuel and sleep
shortcuts remain design experiments. Their existing native options can appear
inside Context or Vehicle when the game supplies them. The prototype uses native actions
and does not replace every context menu.

UX reference: [The Shortcut [B42]](https://steamcommunity.com/sharedfiles/filedetails/?id=3470659758).
Its curated shortcuts and explicit action selection informed the prototype; its
code, permanent bar and NeatUI dependency are not bundled.

## Workshop staging and publishing

Run `python3 scripts/stage-workshop.py` to validate and prepare
`~/Zomboid/Workshop/RadialReach`. This is a separate upload copy, with the
[Build 42 versioned layout](https://projectzomboid.com/blog/news/2024/08/tidy-up-time/):

```text
RadialReach/
  workshop.txt
  preview.png
  Contents/mods/RadialReach/
    common/
    42/
      mod.info
      media/
```

Only the `42/` payload goes inside `Contents`; development files are excluded.
The command verifies SHA-256 parity, removes obsolete staged payload files and
keeps the existing upload intact if preparation fails. An optional destination
argument must also end in `Workshop/RadialReach` and be outside this checkout.
The script never uploads, launches the game or changes enabled mods.

The initial title, description, tags and public visibility come from
`workshop/workshop.txt`. The thumbnail is `workshop/preview.png`, sized to the
uploader's [256x256 PNG requirement](https://github.com/TheIndieStone/ProjectZomboidTranslations/blob/master/EN/UI_EN.txt).
Subsequent staging preserves the destination's `workshop.txt` exactly, including
the Workshop ID Steam assigns and edits made in the uploader. Update listing
text in the uploader or the staged file after the first build; changing the
template alone does not overwrite an existing listing. The preview image always
refreshes from the tracked asset. Keep the staged `workshop.txt` backed up after
the first upload: losing its ID can lead to creating a duplicate item.

For the first release:

1. Run `./scripts/sync-previews.sh` after successful validation and confirm Mac
   and Deck payload checksums. Perform the in-game checks below.
2. Run `python3 scripts/stage-workshop.py` for the exact release payload.
3. Open the game yourself and choose **Workshop → Create and update items**.
   Select **RadialReach**, review the listing and visibility, and create a new
   item. Choose the existing item for subsequent releases.
4. Add release notes, review any Steam Workshop agreement, and use the upload
   button. After upload, add gameplay screenshots to the Workshop page and
   verify the listing and downloaded mod.

Keep mod ID `RadialReach`; never enable it together with `DeckHotbarTouch`.
When testing a Workshop subscription, use one active RadialReach copy to avoid
confusing local development files with the downloaded release.

## In-game checks

- On this Mac, test V, left-click submenus and explicit action confirmation,
  right-click, clicking outside the ring, Escape, and Shift+V pass-through near a vehicle or animal. Check
  that the wheel has no title, hints or buttons around the ring. The center
  should stay hidden at neutral unless a suggested action is available.
- Turn each Radial Reach Mod Option off while in game, reopen the wheel and
  check that its sector is gone and the others fill the ring. Turn all three
  off to check the equipment-only wheel, then restore the desired settings.
- With Nearby actions enabled, check its list icon stays centered at the
  bottom with and without a Recent item, and after hiding Food or Vehicle.
- Equip a loose tool or weapon that is not attached to the hotbar. Open the
  wheel: with two attached weapons, Recent should appear between them in the
  counterclockwise group, with the rest of the ring unmoved. Put it away and select Recent to re-equip it through
  the native action. Drop that exact item, reopen the wheel and confirm Recent
  disappears and the first two sectors regain their original size. An equipped
  hotbar item or a non-tool item should not replace Recent.
- Check the side readout while facing several directions. Confirm it swaps
  sides and text alignment with only a quick fade, without text scaling or
  movement within a side. Check that it does not cover the character,
  and remains readable at 1280×800. Empty or inapplicable rows should vanish.
  While aiming with the mouse, move the cursor around and turn the character:
  the entire readout should stay to the cursor's right with stable alignment.
  Hold aim while standing still beyond the selected idle delay and check that
  ordinary rows remain visible. On Deck or controller, turn while aiming and
  check that the side change does not fade the text.
  Compare its smaller, tighter rows with the normal player-side readout;
  the ammo number should be much larger, with a close but clear gap before
  the next row.
  Move the cursor quickly and check that the readout keeps pace smoothly.
  Try the right screen edge, where it should hide rather than cross left.
  On Steam Deck or with a controller, confirm it remains beside the player.
  Test an empty gun, a jammed/select-fire gun, a damaged weapon, an active
  flashlight in either hand, low health/endurance, bleeding, hunger/thirst,
  the two highest Tired levels (including a full bar at maximum fatigue),
  and a Zom-Boy radar contact if available. Toggle individual side indicators
  during play, then the master switch; confirm the panel never intercepts
  clicks or controller actions. Compare the Gruvbox warning, resource and
  radar colors over both dark and bright scenery.
  Stand still, read, eat and sit: ordinary rows should remain for 20 seconds,
  fade out over 3 seconds, and return immediately on movement. Turn on the
  short-delay Mod Option and repeat with a 5-second wait. Confirm critical
  ammo, a jam, very low health, multiple bleeding parts, serious wounds and a
  zombie targeting the character remain visible while still, then clear when
  resolved. Low weapon condition alone should fade out after the chosen delay.
- Press Y with the wheel open near a car, trailer, powered oven, locked door with Pry Open,
  and outdoors in darkness with an inactive equipped light. Move away or change
  the target before pressing; stale suggestions should not dispatch. With a
  controller, Y uses the suggestion, neutral-stick A does not, and R2 on a
  selected sector enters or confirms that sector.
- Test Vehicle beside Context on foot near a car and while seated. Compare its
  choices with native V, confirm a safe action, try a disabled choice and move
  away from the car before confirming a choice. Vehicle release must stay inert.
- Use a controller at 1280×800. Test quick release, root hotbar release action,
  and a right stick already held when opening. Without a suggestion, check
  that the center is hidden until a sector is selected, then disappears after
  recentering the stick. With a suggestion, check that it returns at neutral.
  Select Food, Actions or Vehicle,
  release D-pad left, and confirm the menu with R2. Check left-stick movement
  to dismiss, held-trigger suppression, back at each depth, cancel while still
  holding left, pause and controller disconnect. Release must not execute a
  submenu or center suggestion.
- Check that the vanilla hotbar appears during mouse and keyboard play with its
  switch off. Turn **Hide vanilla hotbar** on and off during play; confirm the
  panel and its tooltip hide, then normal visibility returns. While hidden,
  check that number keys and radial sectors still use saved slot assignments.
  The game should still apply its usual controller visibility behavior.
- Assign weapons/tools to hotbar slots through the normal inventory menu. Test
  equipping, putting away, broken or dropped items, and a changed assignment.
  Attach a flashlight and confirm its radial sector toggles the light without
  moving it into a hand, just like clicking its vanilla hotbar slot.
  With Plysken Attachments Reborn, attach two weapons including one to a bag;
  confirm both appear as direct sectors from the top counterclockwise in saved
  slot order. Attach a hammer and screwdriver and confirm both stay clockwise
  to the right; only the last loose tool belongs in Recent. Check that empty
  sectors stay dim and cannot hover, and that ammo, condition and other
  applicable status appear only in the center for the selected item. Check the
  center disk against a bright scene and verify the text is readable without glow.
  Compare the muted idle sectors with the selected sector and check that the
  center's semibold item name, brighter data values and faint green border remain
  legible at 1280×800. Leave the wheel idle for five seconds and check that it
  fades out smoothly; move the pointer or right stick during the fade and
  check that it remains open at full opacity.
  Hold a slotted weapon, then put it away: its cream diamond should appear and
  disappear. Check that an almost empty gun, a badly worn weapon and a
  nearly drained flashlight or radio gain a faint curved orange mark along the
  full outer edge of their sectors, which
  clears after replenishing or replacing the resource.
- Loot a world container with exact matches and same-named different full types.
  Add/remove copies in nested backpacks and fanny packs; Gruvbox green dots
  should update without recoloring vanilla loot text.
- Test food from a bag, masks, unsuitable food, opening recipes, a too-full player,
  and moving/dropping the item before confirmation. Confirm a food item eats
  one full portion without a further submenu. Test Context's nested actions, disabled choices,
  changing nearby targets, mouse/controller confirmation and an empty context.
- Verify CleanUI/CleanHotBar and Zom-Boy coexist. Check frame cost during looting
  and while the wheel is open; keep idle cost negligible.
