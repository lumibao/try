--!strict
--[[
    EventManager.lua
    Pure-logic randomized event manager. Selects and tracks active random
    events and special encounters based on the current shift stage, with
    weighted selection and cooldowns. No Roblox service calls -> testable.
--]]

local Config = require(script.Parent.Parent.Config.Config)
local Util = require(script.Parent.Parent.Shared.Util)

local EventManager = {}
EventManager.__index = EventManager

--- Create a new event manager bound to a shift stage getter.
function EventManager.new(getStage)
    local self = setmetatable({
        _getStage = getStage or function() return "OPERATIONS" end,
        _active = nil,   -- { id, name, remaining } | nil
        _cooldowns = {}, -- [eventId] = seconds remaining
        listeners = {},
    }, EventManager)
    return self
end

function EventManager:onEvent(fn)
    table.insert(self.listeners, fn)
end

local function fire(self, event)
    for _, fn in self.listeners do
        task.defer(fn, self, event)
    end
end

--- Whether an event with this id is currently active.
function EventManager:isActive(eventId: string): boolean
    return self._active ~= nil and self._active.id == eventId
end

--- Whether an event is on cooldown.
function EventManager:isOnCooldown(eventId: string): boolean
    return (self._cooldowns[eventId] or 0) > 0
end

--- Pick a random eligible random event for the current stage. Returns the
--- event def or nil if none are eligible/available.
function EventManager:rollRandomEvent(): any?
    if self._active then
        return nil
    end
    local stage = self._getStage()
    local candidates = {}
    for _, def in pairs(Config.RANDOM_EVENTS) do
        if def.stage == stage and not self:isOnCooldown(def.name) then
            table.insert(candidates, { value = def, weight = def.weight })
        end
    end
    local chosen = Util.weightedChoice(candidates)
    return chosen or nil
end

--- Activate a random event (or a forced one). Returns false if one is active.
function EventManager:activate(eventDef, id: string?)
    if self._active then
        return false, "An event is already active"
    end
    if not eventDef then
        return false, "No event definition"
    end
    local eventId = id or eventDef.name
    self._active = { id = eventId, name = eventDef.name, remaining = eventDef.duration }
    fire(self, { type = "activate", id = eventId, name = eventDef.name })
    return true
end

--- Force-activate a specific random event by name. Returns the def or nil.
function EventManager:forceEvent(eventName: string)
    local def = Config.RANDOM_EVENTS[eventName]
    if not def then
        return nil
    end
    self:activate(def, eventName)
    return def
end

--- Roll a special encounter eligible for the current stage.
function EventManager:rollSpecialEncounter(): any?
    local stage = self._getStage()
    local candidates = {}
    for _, def in pairs(Config.SPECIAL_ENCOUNTERS) do
        if def.stage == stage then
            table.insert(candidates, { value = def, weight = def.weight })
        end
    end
    local chosen = Util.weightedChoice(candidates)
    return chosen or nil
end

--- Advance the manager by `dt` seconds. Expires the active event and applies
--- cooldowns. Returns the expired event name if one expired, else nil.
function EventManager:tick(dt: number)
    dt = math.max(0, dt)
    local expired = nil
    -- tick cooldowns
    for id, remaining in self._cooldowns do
        local newRem = remaining - dt
        if newRem <= 0 then
            self._cooldowns[id] = nil
        else
            self._cooldowns[id] = newRem
        end
    end
    -- tick active event
    if self._active then
        self._active.remaining -= dt
        if self._active.remaining <= 0 then
            expired = self._active.id
            self._cooldowns[expired] = self._active.remaining + dt + 30
            self._active = nil
            fire(self, { type = "expire", id = expired, name = expired })
        end
    end
    return expired
end

--- Current active event snapshot, or nil.
function EventManager:activeSnapshot()
    return self._active and Util.cloneTable(self._active) or nil
end

--- Clear the active event without cooldown (admin reset).
function EventManager:clearActive()
    if self._active then
        fire(self, { type = "cleared", id = self._active.id, name = self._active.id })
        self._active = nil
        return true
    end
    return false
end

return EventManager
