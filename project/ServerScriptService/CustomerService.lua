--!strict
--[[
    CustomerService.lua (ModuleScript)
    Reusable customer AI framework. Manages spawning, the CustomerStateMachine
    per customer, pathfinding hooks, serving, despawning, and performance
    controls (max concurrent, despawn by distance/time).

    The service owns the authoritative customer list. The GameManager wires
    the SpawnCustomer/RemoveCustomer remotes so clients render local copies.

    Customer visuals are built from ServerStorage templates by the
    EnvironmentBuilder; this service owns behavior, not geometry.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local CustomerStateMachine = require(ReplicatedStorage.Modules.CustomerStateMachine)

local CustomerService = {}
CustomerService.__index = CustomerService

--- Create a customer service. `getStage` returns the current shift stage;
--- `onSpawn`/`onDespawn`/`onServe` are callbacks wired by the GameManager.
function CustomerService.new(getStage, onSpawn, onDespawn, onServe)
    local self = setmetatable({
        _getStage = getStage or function() return "OPERATIONS" end,
        _onSpawn = onSpawn or function() end,
        _onDespawn = onDespawn or function() end,
        _onServe = onServe or function() end,
        _customers = {},  -- [customerId] = { machine, position, spawnTime, served }
        _spawnTimer = 0,
        _specialTimer = 0,
    }, CustomerService)
    return self
end

--- Build a profile for a normal customer archetype.
local function buildProfile(stage)
    local arch = Util.randomChoice(Config.CUSTOMERS.archetypes)
    local itemCount = math.random(arch.itemsMin, arch.itemsMax)
    return {
        archetype = arch.name,
        patience = arch.patience,
        speed = arch.speed,
        items = itemCount,
        shiftStage = stage,
        special = nil,
    }
end

--- Spawn a normal customer. Returns the customer id or nil if at capacity.
function CustomerService:spawnCustomer(position)
    if #self._customers >= Config.CUSTOMERS.maxConcurrent then
        return nil
    end
    local stage = self._getStage()
    local profile = buildProfile(stage)
    local id = Util.newId("cust")
    local machine = CustomerStateMachine.new(profile)
    local customer = {
        id = id,
        machine = machine,
        position = position or Vector3.new(0, 0, 0),
        spawnTime = os.time(),
        served = false,
    }
    self._customers[id] = customer
    machine:onStateChange(function(_m, _old, newState)
        if newState == CustomerStateMachine.STATE.DESPAWNED then
            self:_remove(id)
        end
    end)
    machine:enter()
    self._onSpawn(customer)
    return id
end

--- Spawn a special encounter customer by name. Returns id or nil.
function CustomerService:spawnSpecial(encounterName, position)
    if #self._customers >= Config.CUSTOMERS.maxConcurrent then
        return nil
    end
    local def = Config.SPECIAL_ENCOUNTERS[encounterName]
    if not def then
        return nil
    end
    local stage = self._getStage()
    local profile = {
        archetype = "Mysterious",
        patience = 90,
        speed = 0.7,
        items = 1,
        shiftStage = stage,
        special = encounterName,
    }
    local id = Util.newId("cust")
    local machine = CustomerStateMachine.new(profile)
    local customer = {
        id = id,
        machine = machine,
        position = position or Vector3.new(0, 0, 0),
        spawnTime = os.time(),
        served = false,
    }
    self._customers[id] = customer
    machine:onStateChange(function(_m, _old, newState)
        if newState == CustomerStateMachine.STATE.DESPAWNED then
            self:_remove(id)
        end
    end)
    machine:enter()
    self._onSpawn(customer)
    return id
end

--- Serve a customer (player completed the transaction). Grants the serve
--- callback and moves the customer through pay -> leave.
function CustomerService:serveCustomer(customerId: string): boolean
    local customer = self._customers[customerId]
    if not customer then
        return false
    end
    if customer.served then
        return false
    end
    customer.served = true
    local machine = customer.machine
    if machine.state == CustomerStateMachine.STATE.QUEUE then
        machine:pay()
        machine:payComplete()
    end
    self._onServe(customer)
    return true
end

--- Remove a customer from the world.
function CustomerService:_remove(customerId: string)
    local customer = self._customers[customerId]
    if not customer then
        return
    end
    self._customers[customerId] = nil
    self._onDespawn(customer)
end

function CustomerService:removeCustomer(customerId: string)
    self._remove(customerId)
end

--- Get a customer's snapshot for network sync.
function CustomerService:getSnapshot(customerId: string)
    local customer = self._customers[customerId]
    if not customer then
        return nil
    end
    return {
        id = customer.id,
        position = customer.position,
        state = customer.machine:snapshot(),
    }
end

--- Advance all customers by dt. Handles spawn pacing and despawning.
function CustomerService:tick(dt: number, spawnInterval: number?)
    dt = math.max(0, dt)
    -- tick each customer
    for id, customer in self._customers do
        customer.machine:tick(dt)
        -- despawn by age
        if os.time() - customer.spawnTime > Config.CUSTOMERS.despawnAfterSeconds then
            if customer.machine.state ~= CustomerStateMachine.STATE.DESPAWNED then
                customer.machine:timeout()
            end
        end
    end
    -- pacing: spawn normal customers based on stage multiplier
    self._spawnTimer -= dt
    if self._spawnTimer <= 0 then
        local stage = self._getStage()
        local multiplier = Config.SHIFT.customerRateMultipliers[stage] or 0
        if multiplier > 0 and #self._customers < Config.CUSTOMERS.maxConcurrent then
            self:spawnCustomer()
        end
        local baseInterval = spawnInterval or Config.CUSTOMERS.baseSpawnInterval
        self._spawnTimer = baseInterval / math.max(0.2, multiplier)
    end
end

function CustomerService:getCustomerCount(): number
    return #self._customers
end

function CustomerService:listCustomers()
    local out = {}
    for id, customer in self._customers do
        table.insert(out, {
            id = id,
            state = customer.machine.state,
            special = customer.machine.special,
        })
    end
    return out
end

function CustomerService:clearAll()
    for id in self._customers do
        self._customers[id].machine:despawn()
    end
    -- forced cleanup of any stragglers
    for id in self._customers do
        self._remove(id)
    end
end

return CustomerService
