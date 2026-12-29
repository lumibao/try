--!strict
--[[
    ShiftService.lua (ModuleScript)
    Drives the shift lifecycle using the ShiftStateMachine. Broadcasts shift
    state changes to all clients and coordinates payout/results on completion.

    Logic-only: it does not touch the network directly. The GameManager wires
    the state-change listener to broadcast via the ShiftStateChanged remote.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local ShiftStateMachine = require(ReplicatedStorage.Modules.ShiftStateMachine)
local EconomySystem = require(ReplicatedStorage.Modules.EconomySystem)

local ShiftService = {}
ShiftService.__index = ShiftService

--- Create a shift service. `getPlayerCount` returns the current server player
--- count; `onComplete` is called with the shift result on completion.
function ShiftService.new(getPlayerCount, onComplete)
    local self = setmetatable({
        _machine = ShiftStateMachine.new(),
        _getPlayerCount = getPlayerCount or function() return 1 end,
        _onComplete = onComplete or function() end,
        _completed = false,
    }, ShiftService)
    self._machine:onStateChange(function(_machine, _old, newState, stage)
        if newState == ShiftStateMachine.STATE.COMPLETED then
            self:_finalize()
        end
    end)
    return self
end

function ShiftService:_finalize()
    if self._completed then
        return
    end
    self._completed = true
    local snapshot = self._machine:snapshot()
    local playerCount = self._getPlayerCount()
    local result = EconomySystem.applyShift(self._store, playerCount, true)
    self._onComplete(result, snapshot)
end

--- Bind the shared store economy (from PlayerDataService).
function ShiftService:setStore(store)
    self._store = store
end

function ShiftService:getMachine()
    return self._machine
end

function ShiftService:start()
    self._completed = false
    return self._machine:start()
end

function ShiftService:endShift()
    -- force-complete the shift regardless of stage
    if self._machine.state == ShiftStateMachine.STATE.IDLE then
        return false, "No active shift"
    end
    self._machine.state = ShiftStateMachine.STATE.RUNNING
    -- jump to last stage and complete
    self._machine:setStage("RESULTS")
    self._machine:tick(self._machine:stageRemaining() + 1)
    return true
end

function ShiftService:pause()
    return self._machine:pause()
end

function ShiftService:resume()
    return self._machine:resume()
end

function ShiftService:setStage(stageName)
    return self._machine:setStage(stageName)
end

function ShiftService:setTime(minutes)
    -- admin settime: clamp the stage elapsed so the stage finishes in `minutes`.
    if not self._machine.currentStage then
        return false
    end
    local remaining = minutes * 60
    self._machine.stageElapsed = math.max(0, (self._machine:stageRemaining() - remaining))
    return true
end

function ShiftService:tick(dt)
    return self._machine:tick(dt)
end

function ShiftService:snapshot()
    return self._machine:snapshot()
end

function ShiftService:isRunning(): boolean
    return self._machine.state == ShiftStateMachine.STATE.RUNNING
        or self._machine.state == ShiftStateMachine.STATE.PAUSED
end

return ShiftService
