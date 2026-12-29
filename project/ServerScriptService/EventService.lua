--!strict
--[[
    EventService.lua (ModuleScript)
    Drives randomized events and special encounters using the EventManager.
    On activation/expiry, it notifies the GameManager to broadcast to clients
    and trigger world effects (blackout, CCTV anomaly, etc.).

    Logic-only; network broadcast is wired by the GameManager via listeners.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local EventManager = require(ReplicatedStorage.Modules.EventManager)

local EventService = {}
EventService.__index = EventService

--- Create an event service. `getStage` returns the current shift stage name;
--- `onEvent` is called with { type, id, name } on activate/expire/cleared.
function EventService.new(getStage, onEvent)
    local self = setmetatable({
        _manager = EventManager.new(getStage),
        _onEvent = onEvent or function() end,
        _specialCooldowns = {}, -- [encounterName] = seconds
    }, EventService)
    self._manager:onEvent(function(_m, event)
        self._onEvent(event)
    end)
    return self
end

function EventService:getManager()
    return self._manager
end

--- Roll and activate a random event for the current stage, if none active.
function EventService:tryRandomEvent()
    if self._manager._active then
        return nil
    end
    local def = self._manager:rollRandomEvent()
    if not def then
        return nil
    end
    self._manager:activate(def)
    return def
end

--- Force a specific random event by name (admin).
function EventService:forceEvent(eventName: string)
    return self._manager:forceEvent(eventName)
end

--- Roll a special encounter for the current stage. Respects a per-encounter
--- cooldown so they don't spam. Returns the encounter def or nil.
function EventService:trySpecialEncounter(dt: number)
    for name, remaining in self._specialCooldowns do
        local newRem = remaining - dt
        if newRem <= 0 then
            self._specialCooldowns[name] = nil
        else
            self._specialCooldowns[name] = newRem
        end
    end
    local def = self._manager:rollSpecialEncounter()
    if not def then
        return nil
    end
    if self._specialCooldowns[def.name] then
        return nil
    end
    self._specialCooldowns[def.name] = 120 -- 2 min between repeats of same special
    return def
end

function EventService:clearActive()
    return self._manager:clearActive()
end

function EventService:tick(dt: number)
    return self._manager:tick(dt)
end

function EventService:activeSnapshot()
    return self._manager:activeSnapshot()
end

return EventService
