# Steam Deck left-trackpad input for Knox Deck

Follow-up: the user approved an **R2-only** prototype. The implemented candidate
and separate Steam Input template are described in
[steam-input/README.md](../../steam-input/README.md), tracked as COD-228.
The research below records the preceding investigation; its click-to-confirm
suggestion was superseded by the user's R2-only requirement. Native Deck
acceptance is still pending.

Research date: 2026-11-04. Research only: no game, Steam, controller-layout,
configuration or deployment changes were made. Valve documentation establishes
available mapping mechanisms; installed Lua establishes current Knox Deck
behavior. Neither is a native Steam Deck acceptance test.

## Finding

Touching the left pad can supply an opener independently of clicking it. Pad
position can then drive a radial through emulated joystick axes or an absolute
mouse region. This needs a matching Steam Input layout; a Lua-only mod should
not assume that emulated inputs retain their physical trackpad identity.
[Valve: legacy bindings](https://partner.steamgames.com/doc/features/steam_controller/legacy_mode)
and [mouse regions](https://partner.steamgames.com/doc/features/steam_controller/mouse_regions).

The documented fit for **literal pad-location selection** is Mouse Region. An
emulated right-stick path could preserve current controller presentation and R2
confirmation; Joystick Move also documents a separate Touch Binding. Initial
contact coordinates, modern output options and focus still need verification.
Neither is a verified working Knox Deck configuration.

## Touch, click and activation lifetime

Valve documents separate Mouse Region Touch Binding and Click Binding. Touch
holds its binding until contact ends; click needs a pad press. Joystick Move
outputs joystick input and its Additional Settings include Touch Binding.
Mouse Joystick feels like a mouse but emits joystick
output, so it should not be confused with a pad-position selector. Disable
trackball momentum for a touch-lifetime experiment: in modes supporting it,
momentum can postpone release until movement decays.
[Valve: input source modes](https://partner.steamgames.com/doc/features/steam_controller/input_source_modes).

The digital binding's activator determines its lifetime:

| Activator | Documented behavior | Consequence for a radial opener |
| --- | --- | --- |
| Regular Press | Held from press to release | Suitable for a true held-open signal. |
| Start Press | Brief activation at press, even if held | Suitable for an open/toggle event; not held-state detection. |
| Release Press | Brief activation at release | Separate release event; not proof of continuous hold. |
| Toggle | Remains active after release until pressed again | Avoid for a touch-held session. |

Valve also documents start/end delays and turbo. Proposed experiments should
leave those disabled to avoid making a single touch generate repeated or delayed
input. [Valve: activators](https://partner.steamgames.com/doc/features/steam_controller/activators).

## Position mapping

Mouse Region maps a pad location to a repeatable screen location and supports
region placement/scaling. It does not automatically click or execute anything.
That is a useful separation: contact opens, position highlights, deliberate
click confirms. Its center/extent must match the wheel's screen center/radius;
1280×800, external display and split-screen geometry require separate checking.
The geometry requirement is an implementation inference from this mapping,
not a guarantee of calibration across resolutions.
[Valve: mouse regions](https://partner.steamgames.com/doc/features/steam_controller/mouse_regions).

Ordinary mouse-style movement is not the same promise as mapping each pad
location to a fixed on-screen location. Prefer the explicitly documented Mouse
Region behavior when absolute position is the requirement. Region supports
optional cursor restoration on stopping; its event ordering against mod closure
still needs testing.
[Valve: input source modes](https://partner.steamgames.com/doc/features/steam_controller/input_source_modes).

For a joystick path, Steam Input's native `joystick_move` data uses -1…1 current
position. This supports the conceptual fit for radial direction, but does not
establish the exact output of today's Deck legacy pad-to-right-stick settings.
Verify off-center first touch, deadzone, inversion and finger lift in the actual
client. [Valve: developer integration](https://partner.steamgames.com/doc/features/steam_controller/getting_started_for_devs).

## Existing Knox Deck constraints

The following claims are from the repository as read during this research:

- `42/media/lua/client/RadialReach.lua:19–48`: plain V toggles a mouse wheel;
  V release is suppressed. Therefore touch → V can open it, but lifting the
  finger will not automatically close it. Sending V again at release is fragile:
  if confirmation already closed the wheel, the release could reopen it.
- `42/media/lua/client/RadialReach/Wheel.lua:530–575`: controller selection reads
  aiming/right-stick axes; left movement axes can dismiss the wheel. A left-pad
  mapping to the **left** virtual stick would therefore be the wrong path.
- `Wheel.lua:841–855`: D-pad-left release can confirm an eligible highlighted
  root action. Mapping touch-held to the existing D-pad-left opener and pad
  position to right-stick axes risks executing on finger lift. A touch session
  needs an explicit release policy; merely reusing this opener is insufficient
  when confirmation must remain deliberate.
- `Session.lua:16–30` and `Wheel.lua:880–881`: opening with a non-neutral
  right-stick vector requires recentering before selection. An off-center pad
  contact may therefore appear unresponsive until the finger passes through
  the center. A dedicated touch session must define its initial-contact rule
  without removing that protection for ordinary stick sessions.
- `Wheel.lua:776–804`: mouse-down confirms; mouse-up is inert. Preserve that
  distinction for a pad-click mapping and consume closing events so a following
  release cannot affect gameplay or a newly opened native UI.
- `AGENTS.md`: existing controller selection is right-stick only and preserves
  deliberate confirmation. A new touch path should be an explicit optional input
  adapter with shared navigation/action dispatch, not an implicit change to all
  controllers.

## Steam overlay menus are a different path

Valve's Radial Menu is drawn by the Steam overlay and can bind static legacy
inputs. It is not Knox Deck's dynamic Lua menu. Its Touch Release/Modeshift End
style explicitly executes when contact/modeshift ends; Always continuously
executes while highlighted. Use Button Click if evaluating a separate Steam menu
with deliberate confirmation. Keeping its entries synchronized with dynamic
inventory/provider menus would be additional product work.
[Valve: radial menus](https://partner.steamgames.com/doc/features/steam_controller/radial_menus).

## Native API and Deck gating

Native Steam Input actions require game integration: action definitions, SDK
initialization and polling. They are not automatically callable Lua actions just
because a Steam Input layout exists. Legacy keyboard/mouse/gamepad emulation is
the practical boundary for this Lua-only mod unless PZ exposes an appropriate
wrapper. This research found no established Lua wrapper for raw pad coordinates
or Steam Input action handles; that is not proof that no such wrapper exists.
[Valve: developer integration](https://partner.steamgames.com/doc/features/steam_controller/getting_started_for_devs).

The installed first-party Build 42 Lua calls `isSteamRunningOnSteamDeck()` in
`/Users/visinescu/Library/Application Support/Steam/steamapps/common/ProjectZomboid/Project Zomboid.app/Contents/Java/media/lua/client/OptionScreens/MainScreen.lua:1572`.
This establishes a PZ-side host-detection function in that installation, without
executing it. Valve marks the similarly named SDK method deprecated since SDK
1.65 and documents `IsRunningOnSteamHardware()` as a broader host query. That
does not establish the SDK version or behavior inside the user's PZ runtime.
[Valve: ISteamUtils](https://partner.steamgames.com/doc/api/ISteamUtils).

Additional offline verification on this Mac: the recorded game version is
`42.21.0`, revision `4a0e9546ec`; the Steam app manifest reports build
`25485521`. Class-file member tables in the installed `projectzomboid.jar`
contain `LuaManager.GlobalObject.isSteamRunningOnSteamDeck()`, ordinary
controller-axis queries and aiming/movement-axis queries. The inspected
`LuaManager.GlobalObject`, `SteamUtils`, `JoypadManager` and nested `Joypad`
classes have no trackpad/touch query methods; the main JAR has no class names
containing `SteamInput`, `SteamController`, `trackpad` or `touchpad`. This is a
bounded inspection of those classes, not an exhaustive proof about dependencies,
raw HID access or the Windows/Proton build deployed on Deck. The public
[PZ global API reference](https://projectzomboid.com/modding/zombie/Lua/LuaManager.GlobalObject.html)
also lists Deck detection and ordinary controller axes.

Host detection and input origin are different. Steam Input can identify a
controller model through `GetInputTypeForHandle`, but that is an SDK API, not an
established PZ Lua capability. An emulated keyboard key or right-stick vector
alone does not distinguish Deck left-pad input from another device producing the
same event. Proposed gating: capability-check the PZ Deck function, offer an
explicit opt-in setting, and document the required layout; do not infer pad
availability from controller names, screen size or operating system.
[Valve: ISteamInput](https://partner.steamgames.com/doc/api/ISteamInput).

## Recommended next experiment

First decide whether touch selects only or also confirms on release. The stated
existing interaction favors touch-open, slide-highlight, click/R2-confirm and
lift-cancel. Implementing it requires no additional action provider system.

1. Prototype Joystick Move with right-stick output, a separate held touch command
   and pad click → R2. Valve documents touch+joystick, but initial coordinates
   and the exact modern output profile remain unverified. Use a dedicated held
   keyboard marker with a Deck-gated controller-mode Lua opener.
2. Mouse Region explicitly supports both held Touch Binding and Click Binding.
   It is the documented fallback: reuse position hit-testing in a dedicated
   touch-wheel session that retains controller focus and input ownership. Plain
   V's existing mouse mode is not a production mixed-mode solution: it toggles
   rather than follows touch, and lacks the controller opener's button ownership.
   Release must cancel safely after dispatch/UI changes, suppress reopen until
   lift, and preserve aim-until-centered handling.
3. Check contact without click; center/off-center first touch; slide through
   sectors; click/R2 once; lift without confirming; reopen after dispatch; submenu
   entry/back; overlay interruption; disconnect; active physical right stick;
   and return to normal movement/aim. Confirm that no release executes/reopens.
   Verify touch/axis event ordering so pad movement cannot briefly aim before
   the wheel takes focus, and verify confirmation cannot leak into an attack.

Mixed mouse/gamepad input needs native checking. Valve identifies blocked
controller input and switching prompts as common mixed-input failures; its
recommendation is simultaneous support. That recommendation is not evidence
that PZ or the current mod already handles the proposed layout correctly.
[Valve: hardware recommendations](https://partner.steamgames.com/doc/steamhardware/recommendations).

No native Deck touch, timing, focus, cursor, haptic or action-dispatch acceptance
was obtained. No layout was installed, exported or shared.
