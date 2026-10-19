local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local Session = require "RadialReach/Session"
local entries = {}
for index = 1, 12 do entries[index] = { label = tostring(index) } end
entries[4].category = "context"
entries[4].children = { { label = "Equip", action = "equipment" } }
local session = Session.new(entries, 0, 0)
assert(Session.dismissOnRelease(session) and not Session.highlighted(session),
    "press/release without right-stick movement must dismiss without an action")
Session.sample(session, 0.1, 0.1)
assert(Session.dismissOnRelease(session), "stick drift must not latch or select")
Session.sample(session, 1, 0)
assert(session.latched and session.selected == 4 and not Session.dismissOnRelease(session),
    "right-stick selection must latch and keep the wheel after D-pad release")
assert(Session.enter(session) and #session.pages == 2 and not Session.highlighted(session))
Session.sample(session, 1, 0)
assert(Session.highlighted(session).action == "equipment" and not session.needsCenter,
    "entering must let a held direction select on the child page without recentering")
Session.sample(session, 0, 0)
assert(not Session.highlighted(session), "releasing the stick must clear the carried selection")
Session.sample(session, 0, -1)
assert(Session.highlighted(session).action == "equipment")
local childPage = Session.page(session)
assert(childPage.category == "context")
assert(Session.back(session) and #session.pages == 1 and session.selected == 4
    and session.needsCenter, "back must restore the parent highlight with a center gate")
Session.sample(session, 1, 0)
assert(session.selected == 4 and session.needsCenter,
    "a held stick must not change the restored parent highlight")
Session.sample(session, 0, 0)
Session.sample(session, 0, 0)
assert(session.selected == 4 and not session.needsCenter,
    "neutral must keep a restored highlight without selecting another sector")
assert(Session.enter(session) and Session.page(session) == childPage and session.selected == 1,
    "reentering must reuse the page and its last highlight during this opening")
Session.sample(session, 1, 0)
assert(session.selected == 1 and not session.needsCenter,
    "a held direction must remain usable when reentering a remembered submenu")
assert(Session.back(session))
assert(not Session.enter(session), "restored menus cannot reopen before stick recentering")
Session.sample(session, 0, 0)
Session.sample(session, -1, 0)
assert(session.selected == 10, "counterclockwise sectors must use the same right-stick input")
Session.sample(session, -0.5, -math.sqrt(3) / 2)
assert(session.selected == 12,
    "upper-left tool sectors must map to their drawn position")
Session.sample(session, -1, 0)
entries[10].enabled = false
assert(not Session.enter(session), "disabled slices must not enter a submenu")
assert(not Session.back(session), "back at the root must signal dismissal")
session = Session.new(entries, 1, 0)
Session.sample(session, 1, 0)
assert(Session.dismissOnRelease(session), "an already-held aim stick must not latch on opening")
Session.sample(session, 0, 0)
Session.sample(session, 1, 0)
assert(session.latched)
-- A second opening must have no navigation memory from the previous wheel.
local fresh = Session.new(entries, 0, 0)
assert(not fresh.selected and next(Session.page(fresh).children) == nil)
print("[RadialReach test] latch, submenu and cancellation state passed")
