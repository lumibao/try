--!strict
--[[
    InteractionSystem.lua
    Pure-logic job registry and validation for player interactions.

    Defines every interactive job, its required tool/location, duration, and
    authorization. The server-side InteractionService reads this to validate
    client InteractionRequest calls. No Roblox service calls -> unit-testable.
--]]

local Config = require(script.Parent.Parent.Config.Config)

local InteractionSystem = {}

-- Job type ids. Each maps to a configuration block.
InteractionSystem.JOBS = {
    SCAN = "SCAN",          -- Scan a product at checkout
    BAG = "BAG",            -- Bag a customer's purchase
    COOK = "COOK",          -- Prepare food at the food-prep station
    STOCK = "STOCK",        -- Restock grocery shelves
    REFILL_FRIDGE = "REFILL_FRIDGE", -- Restock refrigeration
    CLEAN = "CLEAN",        -- Clean the floor
    REPAIR = "REPAIR",      -- Repair equipment
    SERVE_CUSTOMER = "SERVE_CUSTOMER", -- Complete a customer transaction
    WASH_DISHES = "WASH_DISHES",      -- Break room task
}

-- Job definitions. `duration` comes from Config.INTERACTIONS.
-- `authorizedRole` is the minimum role needed to perform admin-style tasks;
-- normal jobs require no special role (any player on shift).
InteractionSystem.DEFINITIONS = {
    [InteractionSystem.JOBS.SCAN] = {
        name = "Scan Product",
        duration = Config.INTERACTIONS.scanTime,
        xp = Config.ECONOMY.xpPerInteraction,
        requiresShift = true,
    },
    [InteractionSystem.JOBS.BAG] = {
        name = "Bag Purchase",
        duration = Config.INTERACTIONS.bagTime,
        xp = Config.ECONOMY.xpPerInteraction,
        requiresShift = true,
    },
    [InteractionSystem.JOBS.COOK] = {
        name = "Prepare Food",
        duration = Config.INTERACTIONS.cookTime,
        xp = Config.ECONOMY.xpPerInteraction * 2,
        requiresShift = true,
    },
    [InteractionSystem.JOBS.STOCK] = {
        name = "Stock Shelves",
        duration = Config.INTERACTIONS.stockTime,
        xp = Config.ECONOMY.xpPerInteraction,
        requiresShift = true,
    },
    [InteractionSystem.JOBS.REFILL_FRIDGE] = {
        name = "Restock Refrigerator",
        duration = Config.INTERACTIONS.fridgeRestockTime,
        xp = Config.ECONOMY.xpPerInteraction,
        requiresShift = true,
    },
    [InteractionSystem.JOBS.CLEAN] = {
        name = "Clean Floor",
        duration = Config.INTERACTIONS.cleanTime,
        xp = Config.ECONOMY.xpPerInteraction,
        requiresShift = true,
    },
    [InteractionSystem.JOBS.REPAIR] = {
        name = "Repair Equipment",
        duration = Config.INTERACTIONS.repairTime,
        xp = Config.ECONOMY.xpPerInteraction * 2,
        requiresShift = true,
    },
    [InteractionSystem.JOBS.SERVE_CUSTOMER] = {
        name = "Serve Customer",
        duration = Config.INTERACTIONS.scanTime + Config.INTERACTIONS.bagTime,
        xp = Config.ECONOMY.xpPerCustomerServed,
        requiresShift = true,
    },
    [InteractionSystem.JOBS.WASH_DISHES] = {
        name = "Wash Dishes",
        duration = Config.INTERACTIONS.cleanTime,
        xp = Config.ECONOMY.xpPerInteraction,
        requiresShift = false,
    },
}

--- Returns the definition for a job id, or nil.
function InteractionSystem.get(jobId: string)
    return InteractionSystem.DEFINITIONS[jobId]
end

--- Validate that a job id is known.
function InteractionSystem.isValid(jobId: string): boolean
    return InteractionSystem.DEFINITIONS[jobId] ~= nil
end

--- Returns true if a job requires an active shift.
function InteractionSystem.requiresShift(jobId: string): boolean
    local def = InteractionSystem.DEFINITIONS[jobId]
    return def and def.requiresShift or false
end

--- A "job in progress" registry for a single player. Pure table logic.
local function createJobTracker()
    return {
        active = nil,  -- { jobId, startedAt, targetId } | nil
    }
end

local JobTracker = {}
JobTracker.__index = JobTracker

function JobTracker.new()
    local self = setmetatable({ _tracker = createJobTracker() }, JobTracker)
    return self
end

--- Start a job for the player. Returns false if one is already active or the
--- job is invalid.
function JobTracker:start(jobId: string, targetId: string?)
    if self._tracker.active then
        return false, "Already busy with a job"
    end
    if not InteractionSystem.isValid(jobId) then
        return false, "Invalid job"
    end
    self._tracker.active = { jobId = jobId, targetId = targetId }
    return true
end

--- Finish the active job. Returns the job id and computed xp, or nil.
function JobTracker:finish()
    local active = self._tracker.active
    if not active then
        return nil
    end
    self._tracker.active = nil
    local def = InteractionSystem.DEFINITIONS[active.jobId]
    return { jobId = active.jobId, targetId = active.targetId, xp = def and def.xp or 0 }
end

--- Cancel the active job (e.g. player walked away).
function JobTracker:cancel()
    self._tracker.active = nil
end

function JobTracker:hasActive(): boolean
    return self._tracker.active ~= nil
end

function JobTracker:current()
    return self._tracker.active
end

InteractionSystem.JobTracker = JobTracker

return InteractionSystem
