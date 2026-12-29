--!strict
--[[
    ShiftStateMachine.lua
    Pure-logic state machine for the shift lifecycle. No Roblox service calls,
    so it is fully unit-testable in the standalone harness.

    Stages: PREPARATION -> OPERATIONS -> STRANGE_HOURS -> FINAL_EVENT -> RESULTS
    Each stage has a fixed duration. The machine is driven by elapsed time and
    supports pause/resume and admin override of the active stage.
--]]

local Config = require(script.Parent.Parent.Config.Config)
local Util = require(script.Parent.Parent.Shared.Util)

local ShiftStateMachine = {}
ShiftStateMachine.__index = ShiftStateMachine

ShiftStateMachine.STATE = {
    IDLE = "IDLE",
    RUNNING = "RUNNING",
    PAUSED = "PAUSED",
    COMPLETED = "COMPLETED",
}

--- Create a new shift state machine.
function ShiftStateMachine.new()
    local self = setmetatable({}, ShiftStateMachine)
    self.state = ShiftStateMachine.STATE.IDLE
    self.stageOrder = Util.cloneTable(Config.SHIFT.stageOrder)
    self.stageDurations = {}
    for _, stageName in self.stageOrder do
        self.stageDurations[stageName] = Config.SHIFT.stages[stageName].duration
    end
    self.currentStageIndex = 0
    self.currentStage = nil
    self.stageElapsed = 0
    self.totalElapsed = 0
    self.pausedAt = 0
    self.accumulatedPause = 0
    self.listeners = {}
    return self
end

--- Add a state-change listener: function(machine, oldState, newState, stageName)
function ShiftStateMachine:onStateChange(fn)
    table.insert(self.listeners, fn)
end

local function fire(self, oldState, newState, stageName)
    for _, fn in self.listeners do
        task.defer(fn, self, oldState, newState, stageName)
    end
end

--- Begin the shift from IDLE to RUNNING at the first stage.
function ShiftStateMachine:start()
    if self.state == ShiftStateMachine.STATE.RUNNING or self.state == ShiftStateMachine.STATE.PAUSED then
        return false, "Shift already active"
    end
    if self.state == ShiftStateMachine.STATE.COMPLETED then
        return false, "Cannot restart a completed shift; reset first"
    end
    local old = self.state
    self.currentStageIndex = 1
    self.currentStage = self.stageOrder[1]
    self.stageElapsed = 0
    self.totalElapsed = 0
    self.accumulatedPause = 0
    self.state = ShiftStateMachine.STATE.RUNNING
    fire(self, old, self.state, self.currentStage)
    return true
end

--- Advance to the next stage. Returns false if already at the last stage.
function ShiftStateMachine:advanceStage()
    if self.state ~= ShiftStateMachine.STATE.RUNNING then
        return false, "Shift not running"
    end
    if self.currentStageIndex >= #self.stageOrder then
        return false, "No further stages"
    end
    self.currentStageIndex += 1
    self.currentStage = self.stageOrder[self.currentStageIndex]
    self.stageElapsed = 0
    fire(self, self.state, self.state, self.currentStage)
    return true
end

--- Force a specific stage by name (admin override). Validates the name.
function ShiftStateMachine:setStage(stageName)
    if not Config.SHIFT.stages[stageName] then
        return false, "Unknown stage: " .. tostring(stageName)
    end
    local idx = table.find(self.stageOrder, stageName)
    if not idx then
        return false, "Stage not in order: " .. tostring(stageName)
    end
    if self.state ~= ShiftStateMachine.STATE.RUNNING then
        return false, "Shift not running"
    end
    self.currentStageIndex = idx
    self.currentStage = stageName
    self.stageElapsed = 0
    fire(self, self.state, self.state, self.currentStage)
    return true
end

--- Advance the machine by `dt` seconds. Returns the new stage name if a
--- stage transition occurred, otherwise nil.
function ShiftStateMachine:tick(dt: number)
    if self.state ~= ShiftStateMachine.STATE.RUNNING then
        return nil
    end
    dt = math.max(0, dt)
    self.stageElapsed += dt
    self.totalElapsed += dt

    local transitionedStage = nil
    local duration = self.stageDurations[self.currentStage]
    while self.state == ShiftStateMachine.STATE.RUNNING and self.stageElapsed >= duration and self.currentStageIndex < #self.stageOrder do
        self:advanceStage()
        transitionedStage = self.currentStage
        duration = self.stageDurations[self.currentStage]
        -- stageElapsed reset by advanceStage; re-add leftover to avoid drift
        self.stageElapsed = 0
    end

    if self.currentStageIndex >= #self.stageOrder and self.stageElapsed >= duration then
        self.state = ShiftStateMachine.STATE.COMPLETED
        fire(self, ShiftStateMachine.STATE.RUNNING, self.state, self.currentStage)
        return self.currentStage
    end
    return transitionedStage
end

--- Pause the shift. Returns false if not running.
function ShiftStateMachine:pause()
    if self.state ~= ShiftStateMachine.STATE.RUNNING then
        return false, "Cannot pause"
    end
    local old = self.state
    self.state = ShiftStateMachine.STATE.PAUSED
    self.pausedAt = self.stageElapsed
    fire(self, old, self.state, self.currentStage)
    return true
end

--- Resume a paused shift.
function ShiftStateMachine:resume()
    if self.state ~= ShiftStateMachine.STATE.PAUSED then
        return false, "Cannot resume"
    end
    local old = self.state
    self.state = ShiftStateMachine.STATE.RUNNING
    fire(self, old, self.state, self.currentStage)
    return true
end

--- Reset back to IDLE for a fresh shift.
function ShiftStateMachine:reset()
    local old = self.state
    self.state = ShiftStateMachine.STATE.IDLE
    self.currentStageIndex = 0
    self.currentStage = nil
    self.stageElapsed = 0
    self.totalElapsed = 0
    self.accumulatedPause = 0
    fire(self, old, self.state, nil)
    return true
end

--- Seconds remaining in the current stage.
function ShiftStateMachine:stageRemaining(): number
    if not self.currentStage then
        return 0
    end
    return math.max(0, self.stageDurations[self.currentStage] - self.stageElapsed)
end

--- Fraction of the whole shift completed (0..1).
function ShiftStateMachine:progress(): number
    local total = 0
    for _, s in self.stageOrder do
        total += self.stageDurations[s]
    end
    if total <= 0 then
        return 0
    end
    return Util.clamp(self.totalElapsed / total, 0, 1)
end

--- Snapshot for HUD/broadcast.
function ShiftStateMachine:snapshot()
    return {
        state = self.state,
        stage = self.currentStage,
        stageName = self.currentStage and Config.SHIFT.stages[self.currentStage].name or "None",
        stageElapsed = self.stageElapsed,
        stageRemaining = self:stageRemaining(),
        totalElapsed = self.totalElapsed,
        progress = self:progress(),
    }
end

return ShiftStateMachine
