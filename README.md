# Knox Deck

Requires Project Zomboid **Build 42.21 or later**, the tested compatibility baseline.

A Steam Deck-friendly interface mod for Project Zomboid Build 42, previously
named Radial Reach and the successor to DeckHotbarTouch. The mod ID is now `KnoxDeck`.
The repository, install folder, Lua namespace and ModOptions key remain `RadialReach` so existing settings stay compatible.
Saved vanilla hotbar slot assignments remain the source of equipment shortcuts.
Zom-Boy is not required or modified. Enable only `KnoxDeck`; do not enable the
legacy `RadialReach` or
`DeckHotbarTouch` IDs alongside it.

Tracked work lives under the [Knox Deck epic, COD-27](https://piurel.atlassian.net/browse/COD-27).
Its first completed ticket is [COD-28](https://piurel.atlassian.net/browse/COD-28)
(Essentials action page). Earlier milestones are
[COD-24](https://piurel.atlassian.net/browse/COD-24) (original prototype) and
[COD-25](https://piurel.atlassian.net/browse/COD-25) (UI refinement and release validation).

## Current prototype

- **Steam Deck left trackpad prototype (COD-228):** with the separate
  **Knox Deck Trackpad R2 v3** Steam Input template selected, touch opens, slide
  highlights, **only R2 confirms**, and lift cancels. Pad click/A/Y/X cannot
  confirm a touch session; center R2 uses the displayed primary suggestion.
  Existing D-pad and mouse sessions retain their controls. See
  [setup and the short Deck test](steam-input/README.md). Offline checks cover
  the new input rules; native Deck touch/focus acceptance is pending.

- A subtle sage dot before a loot-row name means you carry that exact full type.
  The index covers main inventory, equipped items, worn bags and nested carried
  bags. World storage is excluded. Names, sorting, selection and item data stay
  unchanged. Dot placement supports vanilla name spacing and CleanUI's scaled
  padding and favorite-star offset without changing either renderer's text.
  Loot-item tooltips add a compact summary such as
  `Carried: 3 (Backpack 2, Inventory 1)`. It uses the native tooltip font,
  ordinary white text, an eight-pixel text inset and native line spacing, wrapping
  within the existing tooltip width. A single location omits the repeated count.
  Nested bags show their path; identical displayed paths combine. Counts use
  exact full types and the same on-demand cache as the dots. Up to four
  locations are named, with remaining counts combined as Other.
- The vanilla hotbar follows the game's normal visibility rules by default.
  **Options → Mods → Knox Deck → Hide vanilla hotbar** hides its panel during
  play when enabled; turning it off restores normal visibility. Saved slot
  assignments and number-key shortcuts still use
  the native slot action. Selecting a radial hotbar item directly performs the
  same action as clicking its vanilla slot, including toggling an attached
  flashlight without equipping it.
  Actual equip eligibility is checked when the user confirms, so opening while
  a timed action finishes does not leave its shortcut permanently disabled.
- A custom transient radial gives each numbered hotbar slot its own sector.
  Empty slots **6, 7 and 8** fall back to carried weapons or tools, including items
  inside bags. Saved assignments always take priority. Fallbacks use one item per
  full item type, skip broken items and types already shown, and keep a stable
  type/ID order. They fill existing sectors after layout, so they do not add or
  move sectors. Confirming uses native bag-transfer/equip/put-away actions and
  rechecks inventory and slot availability; it never assigns items to the hotbar.
  Attached items with Build 42's `Weapon` display category start at the top
  and run counterclockwise in saved slot order. `ToolWeapon` items, including
  hammers and screwdrivers, stay on the right in the clockwise area. Other
  attached items, empty slots, Essentials, Nearby actions and Vehicle keep their
  relative clockwise order.
  Further mod-added slots also get direct sectors.
  When Zom-Boy is enabled, a **Zom-Boy** shortcut borrows an unassigned sector,
  preferring slot 9 beside Essentials. If every hotbar slot is assigned, it adds one
  sector so equipment stays accessible. Disabling Zom-Boy restores the original
  wheel. Confirming opens its terminal through Zom-Boy's existing open command,
  retaining its worn-device requirement and controller focus behavior. This
  optional shortcut supports the primary local player, as Zom-Boy does, and is
  also available while seated. Zom-Boy remains optional; no UI modules are imported.
  A second weapon from Plysken Attachments Reborn therefore appears directly,
  without a More weapons menu. Removing an item leaves its empty slot visible
  (or a carried fallback in slots 6–8)
  in the nonweapon area. Empty sectors show faint slot names; unavailable Essentials
  and Actions sectors show faint purpose labels. These sectors remain very dim and cannot be highlighted. Sector fills,
  icons and labels use muted colors. Item and action icons use a centered
  42-pixel box at every menu depth, preserving each texture's aspect ratio.
  Nearby actions uses a smaller 30-pixel list icon in low-contrast warm gray.
  Category/navigation entries use a shared monochrome set for Essentials, First aid,
  Reload, Food, Smoke and Nearby actions, all in muted warm gray at 55% opacity.
  More pages use the same faded treatment for an ellipsis with a visible label.
  Vehicle uses a detailed painted car key with native inventory-item colors. Native
  submenu categories retain their own icons or identifying text instead of all
  sharing a generic arrow; actual items keep their native textures.
  Narrow gaps separate darker, more opaque charcoal sectors. The selected or
  hovered sector has a subtle sage tint and a three-pixel sage outer rim; the
  tint updates immediately without changing icon size or delaying input.
  A small sage diamond near the inner rim marks a hotbar item held in either
  hand. A faint amber arc just outside the sector's full outer edge flags low
  loaded ammo (25% or less, including a chambered round), low drainable or radio
  charge (20% or less), or low weapon condition (25% or less). Empty or jammed
  guns and broken weapons use soft red. The two marks can appear together and
  update while the wheel is open.
  When a hotbar item is selected, the center shows ammo count (including a
  chambered round), condition, or a relevant charge, contents, or radio battery
  level. The center uses a near-black disk with a two-pixel faint sage ring and
  a plain item name. Ammo values use the native medium font with brighter ivory
  text; supporting condition/resource rows use the small font and muted values.
  Low values use amber and empty/broken values use soft red. Text rows follow
  the inner curve with 18 pixels of padding inside the border; the condition
  bar shares that inset. The palette uses warm charcoal (#282828), ivory
  (#EBDBB2), warm gray (#928374), sage (#A6AD76), amber (#E5A04B) and soft red
  (#E06C5F). The wheel opens immediately at its normal opacity, with no
  animation. Icons and labels stay fixed; submenu changes, selection tint and
  the sage rim update immediately.
  After ten seconds without pointer or right-stick movement or a menu action,
  the wheel closes immediately.
  The center shows selected-sector details while an active sector is selected.
  The center disk always appears with the outer sectors. At neutral, it shows a
  suggested action when one is available; otherwise it shows live health,
  energy, hunger and thirst. The health value leads the typography, with the
  three needs in smaller measured rows below. Nearby suggestions are gathered after the
  first frame so their native menu scan does not delay the wheel opening.
  Each suggestion shows an action icon beside its controller button and wording,
  using provider/native artwork or a list fallback. Clicking the root center
  confirms a displayed suggestion after fresh validation (or opens its chooser);
  clicks on the stats view and submenu centers do nothing. Controller
  suggestions remain on Y/X; A never confirms.

- When enabled, Nearby actions reserves the sector centered at the bottom of
  the wheel. Essentials and Vehicle sit beside it when enabled. Vehicle appears only
  while seated or when vanilla finds a nearby vehicle; otherwise its sector is
  distributed among the remaining entries on the next wheel opening. Essentials also
  appears only when at least one carried food, smoke, native treatment or held-gun
  action is available; otherwise its sector is released until the next eligible
  opening. An injury without an available treatment or a gun with only disabled
  actions does not reserve a sector. Empty hotbar sectors
  move around those anchors as attached items change. Essentials replaces the old
  Food sector with one four-choice page: **First aid**, **Reload**, **Food** and
  **Smoke**. First aid opens injured body parts and the installed Build 42 health
  panel's treatment choices, using carried supplies and native timed actions;
  it does not open a second UI. Reload offers the held gun's available native
  automatic reload action plus its detailed magazine/round/rack choices.
  Food lists only currently edible carried items, hiding uncooked cooking
  ingredients, burnt or rotten food, known poison and unavailable choices. It
  opens All/Half/Quarter choices where native portion rules permit them,
  including opening recipes, masks and normal restrictions. Food dims when
  nothing eligible is carried, and eligibility is checked again before eating.
  Smoke is a direct, single-cigarette action with no submenu. It requires a
  loose native smokable and a nonempty carried ignition item permitted by that
  item's definition, such as a lighter or matches; closed packs are not unpacked
  automatically. Unavailable choices stay dim. Inventory, ignition, held gun,
  ammunition, wound and treatment eligibility are rebuilt before dispatch.
  These pages are gathered on demand and retain selection when backing out;
  reopening the wheel refreshes disabled choices. A muted list icon
  opens vanilla's nearby-object actions inside the radial, including nested and
  mod-added actions.
  While a building/furniture placement cursor is active, nearby world-menu
  capture is skipped so opening the wheel cannot cancel placement. Reopen the
  wheel after placement ends to gather those choices. Confirmation rejects
  substituted callbacks, receivers and object arguments under an unchanged label.
  Vehicle opens the choices from Build 42's native vehicle radial inside this
  wheel, including disabled choices. Highlighting its root sector shows the
  current vehicle's localized name in bold inside the center; long names wrap
  to two lines with an ellipsis when needed. Vehicle targets and choices are rebuilt
  before dispatch. Disabled options remain disabled; targets and options are
  rechecked on confirm. While seated, opening goes directly to the Vehicle page
  when its sector is enabled and native choices are available. B returns to the
  main wheel; the on-foot shortcuts stay dimmed and Essentials is hidden. The controller center stays
  visible at neutral with a prominent Y **Start engine** / **Stop engine** hint
  and a smaller, dimmer B **Back** hint below it. Y uses the offered native engine
  action, only for the driver, with fresh validation before dispatch. Passengers
  and vehicles without a usable native engine action show only Back.
  Ford Transcontinental's optional trailer hitch keeps its own timed action.
  Its freshly rebuilt callback is accepted after matching the truck, menu slot,
  label, attachment icon and player-only argument signature; other vehicle
  actions retain their callback identity checks.
  While the wheel is open in a vehicle, new driving inputs are blocked. Build 42
  does not expose CarController to Lua, so previously sampled throttle or steering
  cannot be explicitly cleared; opening while already driving still needs in-game
  verification. Held R2, L2 or B stays captured after closing until
  release; R2 confirmation on foot also waits for release before restoring gameplay
  input. Wheel-owned button releases cannot reach cruise control, gameplay prompts
  or native stick menus. Native vehicle actions retain their normal dispatch.
- The game's **Options → Mods → Knox Deck** page has separate switches for
  the Essentials, Nearby actions and Vehicle sectors. All three are on by default.
  Turning one off removes its sector, so the remaining sectors expand evenly
  around the ring. Changes take effect when the wheel is next opened, without
  restarting the game. These client Mod Options are separate from sandbox
  settings and are saved independently on the Mac and Deck. The Essentials switch
  retains the old FoodSector preference key. The hotbar switch
  is off by default and takes effect during play.
- **Options → Mods → Knox Deck → Visual preset** offers Quiet, Balanced
  (default) and High visibility. Presets change wheel contrast, warning prominence
  and side-status opacity live, while all individual indicator switches remain
  independent. Balanced uses the standard palette and contrast.
- Submenus keep a compact vertical ancestry stack visible inside the center,
  including at neutral. The last three page names align six pixels beside a
  one-pixel vertical line shifted slightly right; both ends meet the center
  circle. Older ancestors collapse to `…`; long or multiline native labels
  become bounded single-line text. Ancestors use smaller, muted lettering and
  the current page is larger and brighter, with two-pixel row gaps. Selected
  actions and compact status values align below the stack. Controller pages
  show a native R2 confirmation glyph (dimmed until confirmation is ready) and
  B Back; mouse pages show LMB Confirm / RMB Back. These are informational
  hints; submenu centers remain inert. Root Y/X suggestions retain
  their existing layout; seated Vehicle pages also retain their Y engine action.
- Submenus show a small muted warm-gray category mark at 40% opacity to the left of the ancestry line:
  a painted pocket multitool for Essentials, a cross for First aid, rounds for Reload, a bowl for Food,
  a cigarette for Smoke, a list for Nearby actions and a painted key for Vehicle. The Zom-Boy
  shortcut uses a matching painted wrist computer; all three item icons retain their
  native colors and share the vehicle icon's opacity. These three transparent PNGs
  are exported at 128×128 for the 42-pixel sector icons and 18-pixel center marks.
  Nested pages inherit their category. The mark stays visible at neutral, follows the
  wheel's opacity and disappears when the wheel closes. Returning restores the previous page and highlight;
  reopening a visited menu restores its last highlight during that wheel opening.
  A held right-stick direction selects immediately when entering a submenu;
  each level still needs a fresh confirmation. Returning to a parent waits for
  stick recentering before confirmation. Mouse
  highlights persist until the pointer moves; clicks select at the click position.
  Navigation memory clears when the wheel closes. Nearby and vehicle choices are
  gathered once per opening and still revalidated before dispatch.
  Y and X share their nearby-choice collection during opening, including the
  captured vehicle choices and the optional pry fallback; seated opening skips
  unavailable on-foot suggestions. Confirming a single suggestion rebuilds only
  its chosen native menu once. Direct car-entry, oven and held-light suggestions
  recheck their own state without rebuilding menus; choice lists refresh on entry.
  The root wheel draws before Y/X suggestions are collected on a subsequent
  update. A quick Y/X press resolves its suggestion immediately and retains
  native revalidation. Closing before collection cancels the pending work.
- A compact side readout follows the character. Facing screen-right puts it on
  the left with right-aligned values; facing screen-left moves it right and
  left-aligns the values. It fades out and back in over about 90 ms when it
  changes sides. Text and icons keep their size and spacing;
  rows stay vertically aligned instead of tracing the character's outline.
  During mouse aiming on desktop, only ammo and the zombie count sit to the right
  of the aiming cursor, normally 80 pixels away, with left-aligned values. Other
  indicators keep their normal size and position beside the character. The cursor readout
  uses a smaller native font with compact vertical spacing, except for a larger
  ammo count, and follows the cursor without changing sides. Near the right
  screen edge it moves closer to the cursor, then hides if it cannot fit on
  the right. Cursor placement is disabled on Steam Deck, consoles and
  controller play;
  those keep the player-relative readout while aiming. Aiming keeps ordinary
  rows visible regardless of stillness and skips the facing-side fade.
  Ivory text and icons share rows sized from the active font, with icon centers
  aligned to the visible glyphs. Normal player-relative rows keep a five-pixel
  icon-to-value gap; mouse-aim rows keep their existing spacing. A small dark
  shadow aids readability; there is no panel fill or accent edge behind them.
  Both readout panels explicitly pass mouse clicks and movement through to gameplay,
  including over their invisible bounds while hidden or changing aim modes.
  Both readouts sit behind vanilla UI windows, including the character info panel.
  Status text uses 60% opacity in the Balanced preset beside the player and
  while mouse aiming. Ordinary ammo, fire mode, charged lights and radar counts
  use ivory; low resources use amber; empty guns, jams, bleeding, serious wounds
  and targeting warnings use soft red. Icons and values use the same severity
  color on either side of the player. Color does not change which rows persist
  after the idle fade.
  Native Unlimited Ammo replaces the loaded count with ∞ beside the player
  and in the wheel center. Unlimited Endurance
  hides low-endurance warnings; God Mode hides health, bleeding and wound warnings.
  These checks update live when cheats are toggled. Other indicators retain their
  actual readings.
  It shows only applicable values: equipped weapon ammo (including a chambered
  round), a jam, select-fire mode, weapon condition below 20%, charge on an
  active hand-held light, player health below 90, bleeding count, endurance
  below 30, hunger or thirst above 50, a `SLEEP` hint at the two highest native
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
  The sleep hint uses the same compact icon-and-label format as `JAM`, with
  three rising amber Zs beside `SLEEP`.
  The radar integration reads only Zom-Boy's published count and works when
  Zom-Boy is absent. The panel does not take mouse input and hides during the
  wheel, pause, death, or vehicle use. A master switch and separate switches
  for every indicator live in Mod Options; changes apply while playing.
- At the root, the center suggests one action when there is an eligible target: turn off/on
  a nearby powered oven, pry a locked door with optional ST Additions - Pry Open,
  attach/detach a trailer, enter a nearby car, or turn on an equipped portable
  light outdoors in darkness. A locked vehicle door may also offer the Pry Open
  action. Suggestions are gathered when the wheel opens and rechecked on Y or
  a root-center mouse click;
  if none qualifies, the center stays empty. At an available driver door,
  direct entry takes priority: the inner disk shows `Enter car` and
  `Y: Driver seat`. Passenger-door entry identifies the passenger seat instead.
  Entry requires the native usable vehicle/door, an installed unoccupied seat,
  an unblocked entrance and an open, unlocked or natively unlockable door
  (including the game's key-in-door route). The shortcut does not move seat
  contents or substitute another seat. Y repeats all checks before calling
  vanilla's entry action; moving away, locking the door or occupying the seat
  prevents stale dispatch. The hint is hidden while sector details occupy the
  center. The optional mod is never required.


- Y also supports native unbarricading, window climbing, light switches, generator toggles,
  dedicated water-container filling, siphoning and pump refueling. If several
  action types qualify, Y opens an action chooser. Each type uses its nearest
  eligible target from native adjacent interact targeting; water containers get
  individual choices. Refueling uses the nearby pump selected by vanilla.
  Unbarricade appears in the inner circle when vanilla offers an enabled action
  for a nearby wooden, metal-sheet or metal-bar barricade. Y rechecks the same
  target and player-facing barricade before running the native walk/equip/timed
  action, retaining vanilla's tool requirements.
- X is separate: only enabled native electrical/carpentry disassembly options
  qualify, with required tools present. Multiple eligible objects open a filtered
  radial; a single object runs its native action. Metalworking is excluded.
  The Y hint uses larger, brighter text; the X hint is smaller and faded below it.
- With the private RV Interior Repair preview enabled, the root wheel offers
  **Y: Enter RV** when its native entry action is available. Inside an RV,
  **Y: Exit RV** and **X: Light on/off** share the center using larger, dimmed
  controls. Entry/exit use RV Interior’s own action artwork when available,
  with vanilla icons as a fallback for older versions. Light uses the nearest switch in the current loaded room and the
  game's normal walk/toggle action. Entry rechecks native access/danger rules;
  all actions reject stale targets. The game's controller glyph style supplies
  PlayStation Triangle/Square and other equivalents. RV Interior remains
  optional; no RV code or assets are bundled with Knox Deck. The RV Interior
  integration has been confirmed working in user gameplay.
- With CamperVanUI enabled, **Y: Open camper** opens its dashboard for the
  currently accessible vehicle, including while seated. RV entry/exit keeps
  priority when both integrations are available. The optional public
  `dashboard.open` API owns access and window focus; confirmation rechecks the
  provider and exact vehicle. No CamperVanUI code or assets are bundled.
  **Camper Van UI** also appears directly on the first Vehicle actions page
  when accessible, including while seated; select it and confirm with R2 or
  a mouse click. Vehicle-page Y retains its engine shortcut.
- Generated overflow slots such as **More vehicle actions**, **More actions**,
  and **More items** use a three-dot icon and a slightly darker background
  (32/255 rather than 40/255). Ordinary submenus retain category artwork, native
  icons or identifying text and the normal background. Highlighting keeps the
  sage selection color and shows the menu name in the center.
- These shortcuts read enabled native callbacks, never localized label guesses.
  Targets, toggle intent, required tools and selected containers are rechecked
  on confirmation. Water filling includes only the game's Water/WaterContainer
  display categories with free capacity, containing water or empty; cooking
  vessels and Fill All are excluded. Siphoning and refueling retain vanilla's
  hose/container, engine and pump availability checks. Optional Pry Open uses
  its own category, crowbar, strength, lock and barricade checks. No idle world
  scanner is installed. Moving away or losing eligibility cancels dispatch.

- **Sidebar wheel for small-screen controllers** defaults on for Steam Deck and
  off elsewhere. Enable it for other controller setups in **Options → Mods →
  Knox Deck**. While a controller is assigned, the native sidebar buttons
  move into a second wheel. Mouse play retains those sidebar buttons.
  Unknown mod widgets remain visible.
  R1 switches between the equipment and sidebar wheels. Sidebar entries reuse
  native button callbacks and icons: Inventory, Health, Crafting, Building,
  Move Furniture, Search, Animal Zones and Map, plus available debug and
  multiplayer controls. Move Furniture has Pickup, Place, Rotate, Disassemble
  and Repair choices; Map includes the permitted Map/Minimap choices. Extra
  controls use More pages. Native visibility and disabled states determine the
  choices, and actions are rechecked on confirmation. Opening a native window
  closes the wheel first and preserves the window's controller focus.
  The sidebar wheel latches open on D-pad release and uses explicit R2
  confirmation. B backs out of submenus, then returns from the sidebar root to
  equipment; another B closes the equipment root. Each wheel switch requires
  the right stick to recenter. Y/X suggestions belong to the equipment wheel.
  Turning this option off restores the native sidebar during play.

- **Bottom-left weapon display** is enabled by default as a first HUD prototype.
  It replaces the two native held-item widgets on desktop and Deck with a quiet
  244-pixel card, inset 22 pixels from the viewport's left edge. Mouse play keeps
  a 22-pixel bottom inset; controller play reserves at least 128 pixels below
  the card and follows vanilla's button-prompt boundary with a 12-pixel gap.
  Text floats directly over the world, while each held-item icon has a dark
  circular backing at roughly half opacity with a darker rim. There is no
  panel background or condition bar. The main labels and ammo use a darker warm gray; a compact
  two-pass black text shadow keeps them
  readable over bright terrain. Names, condition, ammo and fire mode share the
  same small native font and warm-gray palette. A muted condition percentage
  follows the name with an eight-pixel gap, with space reserved so long names
  cannot overlap it. Ammo sits two pixels beneath the name, with native spacing
  around the slash and a muted fire-mode label such as Single eight pixels after
  capacity. Internal names such as RealSingle are normalized for display.
  The whole text block centers beside the primary circle; jams add a third line
  with the same spacing. Infinity aligns with its adjacent capacity number.
  The card shows the held item's native icon and name, loaded rounds beside
  capacity (both include the chamber), and a smaller off-hand row.
  Primary circles are 56 pixels and secondary circles are 36 pixels, with their
  right edges aligned. Icons
  share an inset square sized to stay inside the circle even at diagonal corners,
  preserving aspect ratio. Tapping either flashlight's icon or circular backing
  toggles it using vanilla activation, sound and multiplayer sync; dragging away
  cancels. Flashlights show battery percentage instead of condition, including
  offhand lights. Other text and icons pass mouse input through.
  Active flashlights use a pale sage fill at the same opacity and retain the dark rim.
  Loaded ammo and capacity share one font size and
  baseline, with the capacity slightly dimmer.
  Text columns align with a compact row gap. Non-firearms center their name beside
  the primary icon without reserving an empty ammo/status row.
  Two-handed items appear once; melee weapons and held
  tools keep their icon/name without a fabricated ammo count. Empty ammo and
  jams use muted red; low ammo uses amber. Unlimited ammo uses
  infinity. The card dims while a wheel is open and hides during pause or death.
  Apart from flashlight-circle taps, it passes mouse input through and reads held items directly without any
  inventory scan. Turning this option off restores the native hand widgets
  during play. Clean Hot Bar's native hand-slot durability circles and overlays
  are clipped with the replaced hand slots; its other features remain available.
  This readout shows loaded rounds and capacity, not reserve ammo.

Controller input:

1. Hold D-pad left to open. Release without moving the right stick to dismiss.
   While seated, it opens the Vehicle page directly and stays open on release;
   B returns to the main wheel. Y starts or stops the engine when available.
2. Select a root-level hotbar item with the **right stick**, then release D-pad
   left to use it immediately. A stick already held when the wheel opens must
   return to center before it can select anything.
3. Selecting a menu sector keeps the wheel open on D-pad release. Press R2 to
   enter the menu or confirm a highlighted item inside it. A is ignored while the wheel is open.
   With the sidebar wheel enabled, R1 switches wheels; otherwise R1 confirms. Y (or the console's equivalent face button)
   uses an available suggested action, including with the stick at neutral.
4. B returns one level, or closes at the root. X at the root dismantles an
   eligible electrical/carpentry object, or opens a filtered chooser when several qualify.
5. Keep the right stick held to select in the same direction through submenus;
   press R2 again to enter or confirm each choice. Letting go clears that
   selection. Recenter after returning to a parent menu. Moving the left stick
   closes the wheel and restores movement. Start
   and Back continue to their normal game behavior.

Mac keyboard/mouse input:

1. Press **V** to open or close the same wheel on foot or in a vehicle. Shift+V
   passes through to the native handler.
2. Hover a sector to select; **left-click** equips/puts away a hotbar item directly
   or enters a highlighted menu.
   Clicks act on button press, matching the vanilla radial. Hovering, mouse
   release and releasing V execute nothing.
   Press **Y** while the wheel is open to use an available suggested action.
   Press **X** for eligible electrical/carpentry dismantling.
   Clicking the root center confirms its displayed suggestion or opens its
   chooser. Empty centers and submenu centers do nothing.
3. **Right-click** returns one level, closing at the root.
4. A click outside the ring closes the wheel at any depth. **Escape** also
   closes it at any depth.

R1/R2 bindings remain prototype controls for Deck testing. Check sidebar wheel
switching, stick recentering, D-pad release without activation, R2 confirmation,
B navigation, native window focus, furniture modes, Map/Minimap, and restoring
the sidebar when the option is disabled. At 1280×800, check the bottom-left
weapon card, ammo changes while firing/reloading, two-handed and off-hand items,
and restoration of both hand widgets when Bottom-left weapon display is off.
The left stick never selects radial entries. Keyboard/mouse inventory, hotbar
keys and native menus keep their normal behavior outside this wheel.

## Development and testing

Repository layout:

| Path | Purpose |
| --- | --- |
| `42/` | Deployable Build 42 mod payload. |
| `tests/` | Lua and Python regression checks. |
| `scripts/` | Validation, preview synchronization, migration and Workshop staging. |
| `workshop/` | Listing template, preview artwork and its source notes. |
| `docs/` | Asset provenance; `docs/archive/` holds the superseded hotbar proof of concept. |

Development source lives in `~/Zomboid/mods/RadialReach` on the Mac. Validate
with `./scripts/validate.sh`, using Homebrew Lua/luac (or `LUA_BIN` and
`LUAC_BIN` in CI) and the Lua 5.1 `unpack` alias. GitHub Actions runs the same
checks on pushes and pull requests. Then run `./scripts/sync-previews.sh`. It
syncs only the `42/` payload and verifies checksum parity on the Mac and Deck.
The Deck copy lives in the active internal Steam-library Proton prefix for app
108600. On first migration, run `./scripts/activate-previews.sh` and
`./scripts/migrate-save-mods.sh` with the game stopped. They back up both
`default.txt` files and each affected save's `mods.txt`, replacing only the old
mod IDs (`RadialReach` or `DeckHotbarTouch`) with `KnoxDeck`. The save-migration
wrapper scans all saves; use it only when all-save migration is requested. For
only the last-played save, run:

```sh
python3 scripts/migrate-save-mods.py <Zomboid-root> --latest --enable --require-stopped
```

Selection comes from
`latestSave.ini`, not directory modification times. None of these scripts
launches the game. Keep the old checkout as a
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

First aid now exposes native wound treatments through Essentials. Sleep and
other contextual systems remain deferred until a product decision; existing
native options can appear inside Nearby actions when supplied. The prototype
uses native actions and does not replace every context menu.

UX reference: [The Shortcut [B42]](https://steamcommunity.com/sharedfiles/filedetails/?id=3470659758).
Its curated shortcuts and explicit action selection informed the prototype; its
code, permanent bar and NeatUI dependency are not bundled.

## Workshop staging and publishing

Run `python3 scripts/stage-workshop.py` to validate and prepare
`~/Zomboid/Workshop/KnoxDeck`. This is a separate upload copy, with the
[Build 42 versioned layout](https://projectzomboid.com/blog/news/2024/08/tidy-up-time/):

```text
KnoxDeck/
  workshop.txt
  preview.png
  Contents/mods/KnoxDeck/
    common/
    42/
      mod.info
      media/
```

Only the `42/` payload goes inside `Contents`; development files are excluded.
The command verifies SHA-256 parity, removes obsolete staged payload files and
keeps the existing upload intact if preparation fails. An optional destination
argument must also end in `Workshop/KnoxDeck` and be outside this checkout.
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
   Select **KnoxDeck**, review the listing and visibility, and create a new
   item. Choose the existing item for subsequent releases.
4. Add release notes, review any Steam Workshop agreement, and use the upload
   button. After upload, add gameplay screenshots to the Workshop page and
   verify the listing and downloaded mod.

Use mod ID `KnoxDeck`; never enable it together with `RadialReach` or `DeckHotbarTouch`.
When testing a Workshop subscription, use one active KnoxDeck copy to avoid
confusing local development files with the downloaded release.

## In-game checks

- On this Mac, test V, left-click submenus and explicit action confirmation,
  right-click, clicking outside the ring, Escape, and Shift+V pass-through near a vehicle or animal. Check
  that the wheel has no title, hints or buttons around the ring. The center
  should show quick stats at neutral when no suggested action is available.
- Turn each Knox Deck Mod Option off while in game, reopen the wheel and
  check that its sector is gone and the others fill the ring. Turn all three
  off to check the equipment-only wheel, then restore the desired settings.
- With Nearby actions enabled, check its list icon stays centered at the
  bottom as hotbar assignments change, and after hiding Essentials or Vehicle.
- Equip a loose tool or weapon that is not attached to the hotbar. Open the
  wheel with it in either hand, after putting it away, and after dropping it.
  The wheel should keep the same sectors and spacing throughout. Attach it to
  a hotbar slot and confirm it appears only in that slot's sector.
- Check the side readout while facing several directions. Confirm it swaps
  sides and text alignment with only a quick fade, without text scaling or
  movement within a side. Check that it does not cover the character,
  and remains readable at 1280×800. Empty or inapplicable rows should vanish.
  While aiming with the mouse, move the cursor around and turn the character:
  only ammo and the zombie count should stay to the cursor's right with stable
  alignment; all other indicators should remain beside the character.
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
  the two highest Tired levels (both showing the same `SLEEP` hint),
  and a Zom-Boy radar contact if available. Toggle individual side indicators
  during play, then the master switch; confirm the panel never intercepts
  clicks or controller actions. Compare ivory, amber and soft-red status colors over both dark and bright scenery.
  Stand still, read, eat and sit: ordinary rows should remain for 20 seconds,
  fade out over 3 seconds, and return immediately on movement. Turn on the
  short-delay Mod Option and repeat with a 5-second wait. Confirm critical
  ammo, a jam, very low health, multiple bleeding parts, serious wounds and a
  zombie targeting the character remain visible while still, then clear when
  resolved. Low weapon condition alone should fade out after the chosen delay.
- Stand beside an accessible driver door and open the wheel without selecting
  a sector. Check `Enter car` / `Y: Driver seat` inside the center, then press Y
  to use the native entry action. Repeat with a locked door without a key, a
  valid key/unlock route, an open or removed door, an occupied or removed seat,
  a blocked entrance, the passenger side and the trunk. Change the seat/lock or
  move away before confirming: stale suggestions must not queue entry or choose
  another seat. Confirm ordinary sector actions still use their normal bindings.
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
  that the root center shows stats immediately, gives selected-sector details
  while selected, then returns to stats after recentering the stick. With a
  suggestion, check that its text replaces stats at neutral.
  Select Essentials, Actions or Vehicle,
  release D-pad left, and confirm the menu with R2. Check left-stick movement
  to dismiss, held-trigger suppression, back at each depth, cancel while still
  holding left, pause and controller disconnect. Release must not execute a
  submenu or center suggestion.
- Check that the vanilla hotbar appears during mouse and keyboard play with its
  switch off. Turn **Hide vanilla hotbar** on and off during play; confirm the
  panel and its tooltip hide, then normal visibility returns. While hidden,
  check that number keys and radial sectors still use saved slot assignments.
  With Clean Hot Bar controller visibility enabled, leave inventory/loot and
  exit the driver's seat; the hidden hotbar must not flash back into view.
  The game should still apply its usual controller visibility behavior.
- Assign weapons/tools to hotbar slots through the normal inventory menu. Test
  equipping, putting away, broken or dropped items, and a changed assignment.
  Attach a flashlight and confirm its radial sector toggles the light without
  moving it into a hand, just like clicking its vanilla hotbar slot.
  With Plysken Attachments Reborn, attach two weapons including one to a bag;
  confirm both appear as direct sectors from the top counterclockwise in saved
  slot order. Attach a hammer and screwdriver and confirm both stay clockwise
  to the right. Check that empty
  sectors stay dim and cannot hover, and that ammo, condition and other
  applicable status appear only in the center for the selected item. Check the
  center disk against a bright scene and verify the text is readable without glow.
  Compare the muted idle sectors with the selected sector and check that the
  center's item name, larger ammo values and faint sage border remain
  legible at 1280×800. Leave the wheel idle for ten seconds and check that it
  closes immediately. Move the pointer or right stick before the timeout and
  check that it resets the ten-second delay.
  Hold a slotted weapon, then put it away: its sage diamond should appear and
  disappear. Check that an almost empty gun, a badly worn weapon and a
  nearly drained flashlight or radio gain a faint curved amber mark along the
  full outer edge of their sectors, which
  clears after replenishing or replacing the resource.
- Check the darker wheel over bright grass, snow and dark interiors. Compare
  the shared Essentials, First aid, Reload, Food, Smoke, Actions, Vehicle and nested-menu symbols with actual item
  textures. Icons should keep their 42-pixel size when selected. Move quickly
  between sectors: the sage rim and tint must both respond immediately.
  Enter and return through menus: contents must switch immediately without
  fading or moving, or leaving a category mark after closing.
  Check ammo in the center against supporting condition values. Compare ordinary,
  low and empty ammo; verify matching ivory/amber/red side text and icons on both
  sides of the character, and amber low health versus red critical health.
- Cycle Visual preset through Quiet, Balanced and High visibility while the
  wheel and side readout are visible. Check contrast and warning prominence over
  bright and dark scenery; confirm individual indicator switches stay unchanged.
- Enter Essentials, Food, Nearby actions and Vehicle, including a nested or More actions
  page. Check the ancestry and category icon stay inside the center at neutral
  and while selecting. Check three visible levels, `…` for deeper paths, small
  ancestor labels, the brighter current page, tight spacing, and a thin line
  meeting the circle at both ends. Try long/localized labels and item statuses;
  confirmation/Back hints must fit without overlap. The category mark sits left
  of the line. Dim confirmation until the existing recenter guard is satisfied.
  Hold the right stick through entry into multiple submenu levels: the same
  direction should select immediately, each level should need a fresh R2
  press, and letting go should clear the highlight.
  Return and reenter: the page and last highlight should return. With a controller,
  keep the stick held during back, try confirming, then recenter and confirm;
  a held stick must not dispatch. Close and reopen to clear navigation memory.
- While seated, open with D-pad left and V: both should start on Vehicle.
  On the controller, check the compact Y engine hint is brighter than B Back
  and that both fit beside the ancestry and R2 hint at neutral and while selecting.
  B should return to the main wheel. Test Y with the engine stopped and running,
  in a passenger seat, and without a usable native engine choice. Confirm that
  D-pad release does not dispatch and a stick held before opening must recenter.
- Hover loot-item tooltips with zero, one and several exact carried matches.
  Check compact white text matching the native tooltip font, nested paths, worn bags without duplicate
  counts, and same-named different item types. Move items between bags and check
  that counts update. Check tooltip borders and text near the screen edges and
  with a controller; native item details should remain intact.
- Loot a world container with exact matches and same-named different full types.
  Add/remove copies in nested backpacks and fanny packs; sage dots
  should update without recoloring vanilla loot text.
- Test food from a bag, masks, unsuitable food, opening recipes, a too-full player,
  and moving/dropping the item before confirmation. Confirm food opens a portion
  submenu and All, Half and Quarter dispatch only their selected native portion.
  Check the four Essentials choices on mouse and controller, including return
  selection. Test First aid with an injury, a healed wound and supplies in bags;
  verify treatments remain inside the radial and use native timed actions.
  Test Reload with loose ammo, a spare magazine, a full gun and a gun switched
  after opening. Test Smoke with loose cigarettes, absent/empty ignition and
  dropping either item before confirmation; one confirm must smoke one cigarette
  with no submenu. Test Context's nested actions, disabled choices,
  changing nearby targets, mouse/controller confirmation and an empty context.
- Verify CleanUI/CleanHotBar and Zom-Boy coexist. Check frame cost during looting
  and while the wheel is open; keep idle cost negligible.
