--!strict
--[[
    test_core.lua
    Unit tests for Config, Util, and the pure-logic state machines.
    Runs under the standalone Luau compiler with the mock Roblox harness.
--]]

local Util = __req("ReplicatedStorage/Shared/Util")
local Config = __req("ReplicatedStorage/Config/Config")
local ShiftStateMachine = __req("ReplicatedStorage/Modules/ShiftStateMachine")
local InteractionSystem = __req("ReplicatedStorage/Modules/InteractionSystem")
local CustomerStateMachine = __req("ReplicatedStorage/Modules/CustomerStateMachine")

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

print("== Util ==")
check("clamp low", Util.clamp(-5, 0, 10) == 0)
check("clamp high", Util.clamp(15, 0, 10) == 10)
check("clamp mid", Util.clamp(5, 0, 10) == 5)
check("lerp", approx(Util.lerp(0, 10, 0.5), 5))
check("invLerp", approx(Util.invLerp(0, 10, 5), 0.5))
check("map", approx(Util.map(5, 0, 10, 0, 100), 50))
check("round", Util.round(3.14159, 2) == 3.14)
check("formatTime M:SS", Util.formatTime(65) == "1:05")
check("formatTime zero", Util.formatTime(0) == "0:00")
check("formatRobux", Util.formatRobux(1234567) == "1,234,567")
check("formatRobux negative", Util.formatRobux(-1000) == "-1,000")
check("weightedChoice picks valid", (Util.weightedChoice({{ value = "A", weight = 1 }}) == "A"))
check("shuffle preserves elements", (function()
    local t = { 1, 2, 3, 4, 5 }
    local s = Util.shuffle(t)
    local copy = {}
    for i = 1, #s do copy[i] = s[i] end
    table.sort(copy)
    return copy[1] == 1 and copy[5] == 5
end)())

print("== Config ==")
check("owner id", Config.OWNER_USER_ID == 2486653722)
check("ownership personal", Config.EXPERIENCE_OWNERSHIP == "PERSONAL")
check("isOwner", Config.isOwner(2486653722) == true)
check("not owner", Config.isOwner(999) == false)
check("roleLevel owner", Config.roleLevel(2486653722) == Config.ROLE_LEVELS.OWNER)
check("roleLevel non-staff nil", Config.roleLevel(12345, {}) == nil)
check("roleLevel staff", Config.roleLevel(555, { [555] = "MODERATOR" }) == Config.ROLE_LEVELS.MODERATOR)
check("hasPermission owner all", Config.hasPermission(2486653722, Config.ROLE_LEVELS.OWNER, {}) == true)
check("hasPermission mod denied admin", Config.hasPermission(1, Config.ROLE_LEVELS.ADMIN, { [1] = "MODERATOR" }) == false)
check("hasPermission admin ok announce", Config.hasPermission(1, Config.ROLE_LEVELS.MODERATOR, { [1] = "ADMIN" }) == true)
check("game pass ids placeholder", Config.GAME_PASSES.NIGHT_SHIFT_VIP.id == 0)
check("colors defined", Config.COLORS.midnightNavy ~= nil and Config.COLORS.neonCyan ~= nil)
check("shift duration ~11min", Config.SHIFT.totalDurationSeconds >= 600 and Config.SHIFT.totalDurationSeconds <= 720)
check("command permissions present", Config.COMMAND_PERMISSIONS.startshift ~= nil)

print("== ShiftStateMachine ==")
local sm = ShiftStateMachine.new()
check("initial idle", sm.state == ShiftStateMachine.STATE.IDLE)
check("start ok", sm:start() == true)
check("running after start", sm.state == ShiftStateMachine.STATE.RUNNING)
check("stage is PREPARATION", sm.currentStage == "PREPARATION")
-- advance through all stages
local stagesVisited = {}
local guard = 0
while sm.state == ShiftStateMachine.STATE.RUNNING and guard < 10000 do
    sm:tick(10)
    if sm.currentStage and not stagesVisited[sm.currentStage] then
        stagesVisited[sm.currentStage] = true
    end
    guard += 1
end
check("reached completion", sm.state == ShiftStateMachine.STATE.COMPLETED)
check("visited PREPARATION", stagesVisited.PREPARATION == true)
check("visited OPERATIONS", stagesVisited.OPERATIONS == true)
check("visited STRANGE_HOURS", stagesVisited.STRANGE_HOURS == true)
check("visited FINAL_EVENT", stagesVisited.FINAL_EVENT == true)
check("visited RESULTS", stagesVisited.RESULTS == true)
check("progress at completion ~1", approx(sm:progress(), 1, 0.05))

local sm2 = ShiftStateMachine.new()
sm2:start()
check("pause ok", sm2:pause() == true)
check("paused state", sm2.state == ShiftStateMachine.STATE.PAUSED)
check("tick while paused does nothing", sm2:tick(10) == nil)
check("resume ok", sm2:resume() == true)
check("resume then tick advances", sm2:tick(100) ~= nil or sm2.stageElapsed > 0)
check("cannot pause when idle", (function()
    local s = ShiftStateMachine.new()
    return s:pause() == false
end)())

print("== InteractionSystem ==")
check("job SCAN valid", InteractionSystem.isValid(InteractionSystem.JOBS.SCAN) == true)
check("job bogus invalid", InteractionSystem.isValid("BOGUS") == false)
check("SCAN duration", InteractionSystem.DEFINITIONS[InteractionSystem.JOBS.SCAN].duration > 0)
check("SERVE_CUSTOMER xp", InteractionSystem.DEFINITIONS[InteractionSystem.JOBS.SERVE_CUSTOMER].xp > 0)
check("requiresShift SCAN", InteractionSystem.requiresShift(InteractionSystem.JOBS.SCAN) == true)

local tracker = InteractionSystem.JobTracker.new()
check("start job ok", tracker:start(InteractionSystem.JOBS.SCAN) == true)
check("has active", tracker:hasActive() == true)
check("cannot start second job", tracker:start(InteractionSystem.JOBS.BAG) == false)
local fin = tracker:finish()
check("finish returns job", fin ~= nil and fin.jobId == InteractionSystem.JOBS.SCAN)
check("finish grants xp", fin.xp > 0)
check("no active after finish", tracker:hasActive() == false)

print("== CustomerStateMachine ==")
local arch = Config.CUSTOMERS.archetypes[1]
local csm = CustomerStateMachine.new({
    archetype = arch.name, patience = arch.patience, speed = arch.speed,
    items = 2, shiftStage = "OPERATIONS",
})
check("initial spawning", csm.state == CustomerStateMachine.STATE.SPAWNING)
check("isSpecial false", csm:isSpecial() == false)
-- drive through lifecycle
local states = {}
guard = 0
while csm.state ~= CustomerStateMachine.STATE.DESPAWNED and guard < 100000 do
    csm:tick(1)
    if not states[csm.state] then states[csm.state] = true end
    guard += 1
end
check("customer eventually despawns", csm.state == CustomerStateMachine.STATE.DESPAWNED)
check("visited ENTERING", states.ENTERING == true)
check("visited BROWSING", states.BROWSING == true)
check("visited QUEUE", states.QUEUE == true)
check("visited PAYING", states.PAYING == true)
check("visited LEAVING", states.LEAVING == true)

-- special encounter
local specialCsm = CustomerStateMachine.new({
    archetype = "Mysterious", patience = 90, speed = 0.7, items = 1,
    shiftStage = "STRANGE_HOURS", special = "SILENT",
})
check("special isSpecial", specialCsm:isSpecial() == true)
check("special snapshot", specialCsm:snapshot().special == "SILENT")

-- timeout when patience depleted while queueing
local impatient = CustomerStateMachine.new({
    archetype = "Impatient", patience = 5, speed = 1.4, items = 1,
    shiftStage = "OPERATIONS",
})
impatient:enter()
impatient:browse()
impatient:queue()
impatient:tick(10)  -- patience should hit 0 -> timeout -> leaving
check("impatient times out to leaving", impatient.state == CustomerStateMachine.STATE.LEAVING or impatient.state == CustomerStateMachine.STATE.TIMEOUT)

print("----")
print(string.format("PASSED: %d, FAILED: %d", passed, failed))
if failed > 0 then
    print("FAILURES: " .. table.concat(failures, ", "))
    error("Tests failed: " .. tostring(failed))
else
    print("ALL CORE TESTS PASSED")
end
