# Knox Deck

Separate Lua-only Project Zomboid Build 42 QoL prototype for COD-24. Preserve mod
ID `RadialReach`, saved vanilla hotbar assignments and native timed actions.
Knox Deck is the player-facing name; keep the RadialReach repository and internal
namespace unchanged.
Track new mod work under the Knox Deck epic COD-27; COD-24 is the original
prototype milestone. COD-28 records the completed Essentials action page.
This is the renamed successor to DeckHotbarTouch; leave that repository and its
payload unchanged, and never enable both mod IDs in the same preview.
Do not couple this mod to Zom-Boy internals or add Java/framework dependencies.

Keep loot indicators render-only and inventory caches on demand. Keep radial
state/navigation, presentation, inventory indexing and action providers separate.
For controller input, use only the right stick for selection; preserve deliberate
confirmation, release/latch behavior, back/cancel, gameplay focus and 1280x800
readability. Plain V opens the mouse wheel: click to enter/confirm, right-click
to return and Escape to cancel. Keep the wheel free of text and controls outside
the ring. A suggested action may fill the center; mouse click or neutral-stick
A confirms it, while selected sectors keep their normal A action. Recheck the
suggestion before dispatch and keep optional mod actions optional. Shift+V passes
to vanilla. Keep native Vehicle choices inside the wheel when available. Do not
add other deferred contextual gameplay systems without a product decision.

Inspect installed Build 42 Lua or primary API documentation before using engine
APIs. Automated checks run on the Mac with `/opt/homebrew/bin/lua` and
`/opt/homebrew/bin/luac`, or with `LUA_BIN`/`LUAC_BIN` in CI. Run
`./scripts/validate.sh` before payload synchronization.
Always commit and push working code after validation. The user has explicitly
approved this for future changes; do not wait for a separate commit/push request.
Sync `42/` to both the Mac local mod and the known Steam Deck Proton destination
using `./scripts/sync-previews.sh`, then confirm checksum parity. The user has
explicitly approved automatic Deck sync for future changes, including removing
stale files within this mod’s deployed `42/` folder; do not ask again. The separate
`./scripts/activate-previews.sh` swaps preview enablement from the old mod ID
to `RadialReach` after a backup. `./scripts/migrate-save-mods.sh` updates
save-specific mod lists with backups. Use both only with the game stopped. Never copy
tests/docs/scripts to the Deck payload. Do not launch or control Project Zomboid
or Steam without the user's explicit request. The user performs in-game tests.
