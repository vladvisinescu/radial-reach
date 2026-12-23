# Optional Nomad Wheels integration

Nomad Wheels retains the mod ID `RVInteriorRepair` and exposes `RVInteriorAPI` v1.
Knox Deck shows **Nomad Wheels** in the wheel center. **Y** enters or exits an RV
and **X** toggles an available light in the current room.

Knox Deck checks capabilities, copies room and vehicle identities and rechecks
eligibility before calling the provider's request methods. Server validation
stays unchanged. The light shortcut uses the native action. Missing capabilities
hide the corresponding shortcuts. Native vehicle actions remain available
independently of these shortcuts.
Native SP/MP, Deck Y/X, mouse/controller focus and 1280×800 acceptance remain
pending for this migration.

# Knox Deck API 1.0.0

`require "KnoxDeck_API"` returns `KnoxDeckAPI` (client). API and mod versions
are independent. Check `hasCapability("actions.register")`, `actions.submenus`
and `suggestions.register`; `getCapabilities()` returns a copy.

`registerAction("Addon.action", definition)` returns true or false/reason.
Definition: label (1–48 chars), optional icon (texture path, max 160 chars), finite
order (default 100), mandatory `getState(player)` and either `execute(player,
targetKey)` or children (1–12 definitions with their own namespaced id fields).
Maximum depth is 3; total registrations, including children, are bounded at 64.
IDs must contain a namespace dot, max 80 chars; duplicates fail atomically.
Definitions are copied, callbacks are isolated with pcall. Do not yield or scan
whole worlds/inventories: callbacks must be quick, bounded and nonblocking.

`getState` returns `{available=true, targetKey="stable-target-and-intent"}` or
`{available=false, disabledReason="Move closer"}` (reason clipped at 96 chars).
An available state requires a nonempty targetKey of at most 128 chars. Include
all target identity/intent needed to reject stale choices; recheck range, items,
permission and context here. Parent submenu states are also rechecked before
leaf dispatch. `execute` must use the owning mod's authoritative request or
native timed action; availability is not authority. Exceptions disable that
provider/action and never break other registrations.

Leaf `suggestionPriority` is optional and finite. Highest available extension
priority wins, deterministic by action ordering/ID on ties. RV entry/exit keeps
its existing priority; extension suggestions precede remaining built-in hints.
Controller suggestions use the existing Y/X shortcuts and focus/dispatch path.
Mouse users can click the root center to confirm the displayed suggestion;
availability and target identity are rechecked before dispatch.
A does not confirm wheel entries; R2 confirms the selected sector.

Extensions share one root gateway: borrow one unassigned hotbar sector or append
exactly one sector when all slots are assigned. No assigned item is replaced.
Root/submenu overflow uses at most 12 entries per page (11 + More). Native action
imports and saved hotbar assignments remain unchanged. Controller selection,
explicit confirmation and back/cancel use existing Session/Wheel behavior.

No provider callbacks run on registration or while the wheel is closed.
Suggestions query at wheel opening; first entry into Extensions snapshots at
most 64 nodes; confirmation probes only the chosen action and ancestors.
`getActions(player)` explicitly evaluates callbacks and returns copied plain-Lua
presentation snapshots. Do not poll it in a render loop. `unregisterAction(id)`
removes a root and descendants. Update by unregister/register; generations make
old open choices stale, including when the ID is reused. Registration lasts for
the Lua session and should happen during addon initialization.

See examples/KnoxDeckExample. Host validation covers callback failure, absent
providers, stale targets/permissions, generation invalidation, full assigned
hotbars, overflow and shared submenu navigation. Native SP/MP action authority,
1280×800 readability, mouse/controller center/submenu focus and return to gameplay
remain pending. Delivery history is tracked in COD-45/COD-136; checksum sync
confirms deployed files, while native acceptance requires a separate in-game test.
