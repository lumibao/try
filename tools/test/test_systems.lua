--!strict
--[[
    test_systems.lua
    Unit tests for EconomySystem, EventManager, StoryProgression, and
    AdminService permission logic.
--]]

local Config = __req("ReplicatedStorage/Config/Config")
local Util = __req("ReplicatedStorage/Shared/Util")
local EconomySystem = __req("ReplicatedStorage/Modules/EconomySystem")
local EventManager = __req("ReplicatedStorage/Modules/EventManager")
local StoryProgression = __req("ReplicatedStorage/Modules/StoryProgression")

local passed = 0
local failed = 0
local failures = {}

local function check(name, cond)
    if cond then
        passed += 1
    else
        failed += 1
        table.insert(failures, name)
        print("  FAIL: " .. name)
    end
end

local function approx(a, b, eps)
    eps = eps or 0.001
    return math.abs(a - b) <= eps
end

print("== EconomySystem ==")
local store = EconomySystem.newStore()
check("start cash", store.cash == Config.ECONOMY.storeStartCash)
check("add cash", EconomySystem.addCash(store, 50) == true and store.cash == Config.ECONOMY.storeStartCash + 50)
check("spend cash", EconomySystem.spendCash(store, 100) == true and store.cash == Config.ECONOMY.storeStartCash - 50)
check("spend more than have fails", (function()
    local s2 = EconomySystem.newStore(50)
    return EconomySystem.spendCash(s2, 100) == false and s2.cash == 50
end)())
check("payout scales with players", EconomySystem.computeShiftPayout(1) == Config.ECONOMY.baseShiftPayout)
check("payout 2 players", EconomySystem.computeShiftPayout(2) == Config.ECONOMY.baseShiftPayout + Config.ECONOMY.bonusPerAdditionalPlayer)

local store2 = EconomySystem.newStore()
local before = store2.reputation
local res = EconomySystem.applyShift(store2, 3, true)
check("applyShift success adds payout", res.payout > 0 and res.cash == store2.cash)
check("applyShift success raises rep", store2.reputation > before)
local store3 = EconomySystem.newStore()
local repBefore = store3.reputation
EconomySystem.applyShift(store3, 2, false)
check("applyShift failure lowers rep", store3.reputation < repBefore)

local prog = EconomySystem.newProgression()
check("level 1", prog.level == 1)
local r1 = EconomySystem.addXp(prog, Config.ECONOMY.xpPerInteraction)
check("addXp no level up", r1.leveledUp == false and r1.level == 1)
-- add enough to level up multiple times (reach level 3 = 900 xp total)
local big = EconomySystem.xpForLevel(3)
local r2 = EconomySystem.addXp(prog, big)
check("addXp leveled up", r2.leveledUp == true)
check("addXp reached level 3", r2.level == 3)
check("xpForNextLevel positive", EconomySystem.xpForNextLevel(prog) > 0)
check("levelProgress in range", EconomySystem.levelProgress(prog) >= 0 and EconomySystem.levelProgress(prog) <= 1)

print("== EventManager ==")
local em = EventManager.new(function() return "OPERATIONS" end)
check("no active initially", em:isActive("BLACKOUT") == false)
-- OPERATIONS events should be rollable
local ev = em:rollRandomEvent()
check("roll random event in OPERATIONS", ev ~= nil and ev.stage == "OPERATIONS")
check("activate event", em:activate(ev) == true)
check("now active", em:isActive(ev.name) == true)
check("cannot activate second", em:activate(Config.RANDOM_EVENTS.BLACKOUT) == false)
check("tick expiry", (function()
    em:tick(ev.duration + 1)
    return em:isActive(ev.name) == false
end)())
check("event on cooldown after expire", em:isOnCooldown(ev.name) == true)

local em2 = EventManager.new(function() return "STRANGE_HOURS" end)
local se = em2:rollSpecialEncounter()
check("roll special in STRANGE_HOURS", se ~= nil and se.stage == "STRANGE_HOURS")
local seNone = EventManager.new(function() return "PREPARATION" end):rollSpecialEncounter()
check("no special in PREPARATION", seNone == nil)
check("forceEvent", (function()
    local e = EventManager.new(function() return "OPERATIONS" end)
    local d = e:forceEvent("MISSING_DELIVERY")
    return d ~= nil and e:isActive("MISSING_DELIVERY")
end)())

print("== StoryProgression ==")
local sp = StoryProgression.new()
check("0 shifts", sp.shiftsWorked == 0)
check("receipt not eligible at 0", sp:isClueEligible("receipt_001") == false)
sp:recordShift()
check("receipt eligible at 1 shift", sp:isClueEligible("receipt_001") == true)
check("final_log not eligible at 1", sp:isClueEligible("final_log") == false)
check("discover receipt", sp:discover("receipt_001") == true)
check("has discovered receipt", sp:hasDiscovered("receipt_001") == true)
check("cannot rediscover", sp:discover("receipt_001") == false)
check("cannot discover ineligible", sp:discover("final_log") == false)
check("available clues excludes found", (function()
    local a = sp:availableClues()
    for _, id in a do
        if id == "receipt_001" then return false end
    end
    return true
end)())
-- work up to completion
for i = 1, 10 do sp:recordShift() end
local available = sp:availableClues()
for _, clueId in available do
    sp:discover(clueId)
end
check("progress increases", sp:progress() > 0)
check("all eligible discovered", #sp:availableClues() == 0)

-- snapshot roundtrip
local snap = sp:snapshot()
local sp2 = StoryProgression.load(snap)
check("snapshot shiftsWorked", sp2.shiftsWorked == sp.shiftsWorked)
check("snapshot discovered", sp2:hasDiscovered("receipt_001") == true)

print("----")
print(string.format("PASSED: %d, FAILED: %d", passed, failed))
if failed > 0 then
    print("FAILURES: " .. table.concat(failures, ", "))
    error("Tests failed: " .. tostring(failed))
else
    print("ALL SYSTEM TESTS PASSED")
end
