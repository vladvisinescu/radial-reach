# Knox Deck

Separate Lua-only Project Zomboid Build 42 QoL prototype for COD-24. Use mod
ID `KnoxDeck` (user-approved unpublished rename on 2026-10-23); preserve saved
vanilla hotbar assignments and native timed actions.
Knox Deck is the player-facing name; keep the RadialReach repository and internal
namespace unchanged.
Track new mod work under the Knox Deck epic COD-27; COD-24 is the original
prototype milestone. COD-28 records the completed Essentials action page.
This succeeds the old RadialReach and DeckHotbarTouch mod IDs. The obsolete
DeckHotbarTouch repository and Mac/Deck payloads were deleted at the user's
request on 2026-11-03, without backups. Do not recreate them or enable legacy
mod IDs alongside KnoxDeck.
Keep the Lua namespace and ModOptions key RadialReach so
existing settings remain compatible.
Do not couple this mod to Zom-Boy internals or add Java/framework dependencies.

Keep loot indicators render-only and inventory caches on demand. Keep radial
state/navigation, presentation, inventory indexing and action providers separate.
For controller input, use only the right stick for selection; preserve deliberate
confirmation, release/latch behavior, back/cancel, gameplay focus and 1280x800
readability. Plain V opens the mouse wheel: click to enter/confirm, right-click
to return and Escape to cancel. Keep the wheel free of text and controls outside
the ring. A suggested action may fill the center; mouse click confirms it.
Controller suggestions use Y/X; R2 confirms selected sectors. A must not confirm
while the wheel is open. Recheck the
suggestion before dispatch and keep optional mod actions optional. Shift+V passes
to vanilla. Keep native Vehicle choices inside the wheel when available. Do not
add other deferred contextual gameplay systems without a product decision.

Inspect installed Build 42 Lua or primary API documentation before using engine
APIs. Automated checks run on the Mac with `/opt/homebrew/bin/lua` and
`/opt/homebrew/bin/luac`, or with `LUA_BIN`/`LUAC_BIN` in CI. Run
`./scripts/validate.sh` before payload synchronization.
Always commit and push working code after validation. The user has explicitly
approved this for future changes; do not wait for a separate commit/push request.
Sync `42/` to the Mac local mod and the Steam Deck's Living World 42.23 instance
using `./scripts/sync-previews.sh`, then confirm checksum parity. The only Deck
development target is `/home/deck/PZ-Instances/LivingWorld-42.23/UserHome/Zomboid/mods/RadialReach/42/`.
The regular Steam game uses Workshop item `3862454272`. Never recreate its local
copy or write to the Workshop download. If Living World is missing, stop the Deck
sync without falling back to another installation. The user has approved automatic
sync and stale file removal within the Living World mod's `42/` folder.
The separate `./scripts/activate-previews.sh` enables `KnoxDeck` in the Mac and
Living World `default.txt` files with backups. Run activation with the game stopped.
Never copy tests/docs/scripts to the Deck payload. Do not launch or control
Project Zomboid or Steam without the user's explicit request. The user performs
in-game tests.
