--!strict
--[[
    CustomerStateMachine.lua
    Pure-logic state machine for customer NPC behavior. Implements the state
    flow: ENTER -> BROWSE -> SHOP -> QUEUE -> PAY -> LEAVE, plus special
    encounter states and failure/timeout recovery.

    No Roblox service calls -> unit-testable. The server CustomerService drives
    this with elapsed time and movement callbacks; the client renders it.
--]]

local Config = require(script.Parent.Parent.Config.Config)
local Util = require(script.Parent.Parent.Shared.Util)

local CustomerStateMachine = {}
CustomerStateMachine.__index = CustomerStateMachine

CustomerStateMachine.STATE = {
    SPAWNING = "SPAWNING",
    ENTERING = "ENTERING",
    BROWSING = "BROWSING",
    SHOP = "SHOP",
    QUEUE = "QUEUE",
    PAYING = "PAYING",
    LEAVING = "LEAVING",
    TIMEOUT = "TIMEOUT",
    DESPAWNED = "DESPAWNED",
}

CustomerStateMachine.SPECIAL = {
    SILENT = "SILENT",
    MIDNIGHT = "MIDNIGHT",
    FORGOTTEN = "FORGOTTEN",
    RETURNING = "RETURNING",
    WRONG = "WRONG",
}

--- Create a new customer state machine from an archetype or special def.
--- `profile` = { archetype, patience, speed, items, special, shiftStage }
function CustomerStateMachine.new(profile)
    local self = setmetatable({}, CustomerStateMachine)
    self.profile = profile
    self.state = CustomerStateMachine.STATE.SPAWNING
    self.stateElapsed = 0
    self.patience = profile.patience or 45
    self.speed = profile.speed or 1.0
    self.itemCount = profile.items or 1
    self.special = profile.special or nil
    self.shiftStage = profile.shiftStage or "OPERATIONS"
    self.visitCount = 1
    self.hasLeftClue = false
    self.browseStops = 0
    self.maxBrowseStops = 2 + math.random(0, 3)
    self.listeners = {}
    return self
end

function CustomerStateMachine:onStateChange(fn)
    table.insert(self.listeners, fn)
end

local function fire(self, old, newState)
    for _, fn in self.listeners do
        task.defer(fn, self, old, newState)
    end
end

local function transition(self, newState)
    if self.state == CustomerStateMachine.STATE.DESPAWNED then
        return false
    end
    local old = self.state
    self.state = newState
    self.stateElapsed = 0
    fire(self, old, newState)
    return true
end

--- Begin entering the store.
function CustomerStateMachine:enter()
    return transition(self, CustomerStateMachine.STATE.ENTERING)
end

--- Begin browsing. Resets the browse stop counter if called fresh.
function CustomerStateMachine:browse()
    self.browseStops = 0
    return transition(self, CustomerStateMachine.STATE.BROWSING)
end

--- Move to the shelf to shop (pick up an item). Decrements remaining items.
function CustomerStateMachine:shop()
    if self.state ~= CustomerStateMachine.STATE.BROWSING then
        return false, "Can only shop while browsing"
    end
    self.itemCount = math.max(0, self.itemCount - 1)
    return transition(self, CustomerStateMachine.STATE.SHOP)
end

--- Join the checkout queue.
function CustomerStateMachine:queue()
    return transition(self, CustomerStateMachine.STATE.QUEUE)
end

--- Begin paying at the counter.
function CustomerStateMachine:pay()
    if self.state ~= CustomerStateMachine.STATE.QUEUE then
        return false, "Must queue before paying"
    end
    return transition(self, CustomerStateMachine.STATE.PAYING)
end

--- Complete payment and begin leaving.
function CustomerStateMachine:payComplete()
    if self.state ~= CustomerStateMachine.STATE.PAYING then
        return false, "Not paying"
    end
    return transition(self, CustomerStateMachine.STATE.LEAVING)
end

--- Begin leaving the store (toward exit).
function CustomerStateMachine:leave()
    return transition(self, CustomerStateMachine.STATE.LEAVING)
end

--- Timeout: customer gives up waiting. Moves to TIMEOUT then leaves.
function CustomerStateMachine:timeout()
    if self.state == CustomerStateMachine.STATE.DESPAWNED then
        return false
    end
    transition(self, CustomerStateMachine.STATE.TIMEOUT)
    transition(self, CustomerStateMachine.STATE.LEAVING)
    return true
end

--- Mark as despawned (removed from world).
function CustomerStateMachine:despawn()
    return transition(self, CustomerStateMachine.STATE.DESPAWNED)
end

--- Advance the machine by `dt` seconds.
--- Handles patience decay while waiting (QUEUE/PAYING) and automatic state
--- progression through the lifecycle. Returns the new state if a transition
--- occurred, otherwise nil.
function CustomerStateMachine:tick(dt: number)
    if self.state == CustomerStateMachine.STATE.DESPAWNED then
        return nil
    end
    dt = math.max(0, dt)
    self.stateElapsed += dt
    local oldState = self.state

    -- patience decay while waiting in queue or paying
    if self.state == CustomerStateMachine.STATE.QUEUE or self.state == CustomerStateMachine.STATE.PAYING then
        self.patience -= dt
        if self.patience <= 0 then
            self:timeout()
            return CustomerStateMachine.STATE.LEAVING
        end
    end

    -- automatic lifecycle progression using speed-scaled timing
    local lifecycle = {
        [CustomerStateMachine.STATE.SPAWNING] = 1.0,
        [CustomerStateMachine.STATE.ENTERING] = 2.0,
        [CustomerStateMachine.STATE.BROWSING] = 4.0,
        [CustomerStateMachine.STATE.SHOP] = 1.5,
        [CustomerStateMachine.STATE.QUEUE] = 3.0,
        [CustomerStateMachine.STATE.PAYING] = 2.0,
        [CustomerStateMachine.STATE.LEAVING] = 3.0,
        [CustomerStateMachine.STATE.TIMEOUT] = 1.0,
    }

    local duration = (lifecycle[self.state] or 3.0) / self.speed
    if self.stateElapsed >= duration then
        local prev = self.state
        if self.state == CustomerStateMachine.STATE.SPAWNING then
            self:enter()
        elseif self.state == CustomerStateMachine.STATE.ENTERING then
            self:browse()
        elseif self.state == CustomerStateMachine.STATE.BROWSING then
            -- wander: browse, occasionally shop
            if self.itemCount > 0 and math.random() < 0.4 then
                self:shop()
            elseif self.browseStops < self.maxBrowseStops then
                self.browseStops += 1
                -- stay browsing
            elseif self.itemCount <= 0 then
                self:queue()
            else
                self:queue()
            end
        elseif self.state == CustomerStateMachine.STATE.SHOP then
            self:browse()
        elseif self.state == CustomerStateMachine.STATE.QUEUE then
            self:pay()
        elseif self.state == CustomerStateMachine.STATE.PAYING then
            self:payComplete()
        elseif self.state == CustomerStateMachine.STATE.LEAVING or self.state == CustomerStateMachine.STATE.TIMEOUT then
            self:despawn()
        end
        if self.state ~= prev then
            return self.state
        end
    end
    return nil
end

--- Whether this customer is a special encounter.
function CustomerStateMachine:isSpecial(): boolean
    return self.special ~= nil
end

--- Whether this customer has already fulfilled its clue-drop on this visit.
function CustomerStateMachine:clueDone(): boolean
    return self.hasLeftClue
end

function CustomerStateMachine:markClueDone()
    self.hasLeftClue = true
end

--- Snapshot for network sync.
function CustomerStateMachine:snapshot()
    return {
        state = self.state,
        stateElapsed = self.stateElapsed,
        patience = math.floor(self.patience),
        itemCount = self.itemCount,
        special = self.special,
        visitCount = self.visitCount,
    }
end

return CustomerStateMachine
