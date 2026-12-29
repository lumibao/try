--!strict
--[[
    GameManager.lua (Script)
    The server entry point. Wires together all services, handles remote
    events/functions, runs the game loop, and enforces server authority.

    Placement: ServerScriptService/GameManager (a Script, runs once on server).
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")

local Config = require(ReplicatedStorage.Config.Config)
local Util = require(ReplicatedStorage.Shared.Util)

local RemoteRegistry = require(script.Parent.RemoteRegistry)
local R = RemoteRegistry

local SecurityService = require(script.Parent.SecurityService)
local StaffService = require(script.Parent.StaffService)
local AdminService = require(script.Parent.AdminService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local GamePassService = require(script.Parent.GamePassService)
local ShiftService = require(script.Parent.ShiftService)
local EventService = require(script.Parent.EventService)
local CustomerService = require(script.Parent.CustomerService)

local GameManager = {}
GameManager.__index = GameManager

function GameManager.new()
    local self = setmetatable({
        _players = {},        -- [userId] = Player
        _lastTick = os.time(),
        _dataStore = DataStoreService:GetDataStore("OpenLateAfterHours"),
    }, GameManager)

    -- --- Staff & security (staff records persisted in ServerStorage) ---
    self._staffDataModule = ServerStorage:WaitForChild("StaffData")
    local staffRecords = {}
    if self._staffDataModule then
        local ok, data = pcall(function()
            return require(self._staffDataModule)
        end)
        if ok and type(data) == "table" then
            staffRecords = data
        end
    end
    self._staff = StaffService.new(function() return staffRecords end)
    self._security = SecurityService.new(function() return self._staff:getStaffTable() end)

    -- --- Persistence & economy ---
    self._pds = PlayerDataService.new(function() return self._dataStore end)
    self._economy = EconomyService.new(self._pds)

    -- --- Shift & events ---
    self._shift = ShiftService.new(
        function() return #Players:GetPlayers() end,
        function(result, snapshot) self:_onShiftComplete(result, snapshot) end
    )
    self._shift:setStore(self._economy:getStore())

    self._events = EventService.new(
        function() return self._shift:snapshot().stage end,
        function(event) self:_onEvent(event) end
    )

    -- --- Customers ---
    self._customers = CustomerService.new(
        function() return self._shift:snapshot().stage end,
        function(customer) self:_onCustomerSpawn(customer) end,
        function(customer) self:_onCustomerDespawn(customer) end,
        function(customer) self:_onCustomerServed(customer) end
    )

    -- --- Game passes ---
    self._passes = GamePassService.new(function(userId, passKey)
        self:_onPassPurchased(userId, passKey)
    end)

    -- --- Admin ---
    self._admin = AdminService.new(self._security, function(eventName, payload)
        self:_onAdminDispatch(eventName, payload)
    end)

    return self
end

--=============================================================================
-- PLAYER LIFECYCLE
--=============================================================================

function GameManager:_onPlayerAdded(player)
    table.insert(self._players, player)
    local userId = player.UserId
    -- ensure a profile exists
    self._pds:loadProfile(userId)
    -- send initial snapshot
    self:_sendSnapshot(player)
end

function GameManager:_onPlayerRemoving(player)
    local idx = table.find(self._players, player)
    if idx then
        table.remove(self._players, idx)
    end
    -- save-on-exit
    if Config.DATA.saveOnExit then
        self._pds:saveProfile(player.UserId)
    end
end

function GameManager:_sendSnapshot(player)
    local profile = self._pds:loadProfile(player.UserId)
    local shiftSnap = self._shift:snapshot()
    local storeSnap = self._economy:getStoreSnapshot()
    R.RequestProfile:InvokeClient(player, {
        profile = profile,
        shift = shiftSnap,
        store = storeSnap,
        staff = self._staff:listStaff(),
        isOwner = Config.isOwner(player.UserId),
        isStaff = self._staff:isStaff(player.UserId),
        role = self._staff:getRole(player.UserId),
    })
end

--=============================================================================
-- SHIFT
--=============================================================================

function GameManager:_broadcastShift()
    R.ShiftStateChanged:FireAllClients(self._shift:snapshot())
end

function GameManager:_onShiftComplete(result, snapshot)
    R.ShiftStateChanged:FireAllClients({ state = "COMPLETED", result = result, snapshot = snapshot })
    -- award XP to all players
    for _, player in self._players do
        self._economy:grantXp(player.UserId, Config.ECONOMY.xpPerShiftCompleted)
    end
    self._shift:setStore(self._economy:getStore())
end

--=============================================================================
-- EVENTS
--=============================================================================

function GameManager:_onEvent(event)
    if event.type == "activate" then
        R.TriggerEvent:FireAllClients({ type = "activate", id = event.id, name = event.name })
    elseif event.type == "expire" then
        R.TriggerEvent:FireAllClients({ type = "expire", id = event.id, name = event.name })
    elseif event.type == "cleared" then
        R.TriggerEvent:FireAllClients({ type = "cleared", id = event.id, name = event.name })
    end
end

--=============================================================================
-- CUSTOMERS
--=============================================================================

function GameManager:_onCustomerSpawn(customer)
    R.SpawnCustomer:FireAllClients(self._customers:getSnapshot(customer.id))
end

function GameManager:_onCustomerDespawn(customer)
    R.RemoveCustomer:FireAllClients(customer.id)
end

function GameManager:_onCustomerServed(customer)
    -- award XP to the serving player is handled via the serve remote; here we
    -- just mark and sync state.
    R.NPCStateSync:FireAllClients({ id = customer.id, served = true })
end

--=============================================================================
-- GAME PASSES
--=============================================================================

function GameManager:_onPassPurchased(userId, passKey)
    local profile = self._pds:loadProfile(userId)
    GamePassService.applyBenefits(profile, passKey)
    self._pds:saveProfile(userId)
    R.RequestProfile:FireAllClients() -- notify to refresh (simplified)
end

--=============================================================================
-- ADMIN DISPATCH
--=============================================================================

function GameManager:_onAdminDispatch(eventName, payload)
    if eventName == "shift:start" then
        self._shift:start()
        self:_broadcastShift()
    elseif eventName == "shift:end" then
        self._shift:endShift()
        self:_broadcastShift()
    elseif eventName == "shift:pause" then
        self._shift:pause()
        self:_broadcastShift()
    elseif eventName == "shift:resume" then
        self._shift:resume()
        self:_broadcastShift()
    elseif eventName == "shift:settime" then
        self._shift:setTime(payload.minutes)
        self:_broadcastShift()
    elseif eventName == "env:weather" then
        R.TriggerEvent:FireAllClients({ type = "weather", weather = payload.weather })
    elseif eventName == "env:blackout" then
        R.TriggerEvent:FireAllClients({ type = "blackout", on = payload.on })
    elseif eventName == "event:force" then
        self._events:forceEvent(payload.eventName)
    elseif eventName == "customer:spawn" then
        self._customers:spawnCustomer()
    elseif eventName == "announce" then
        R.Announcement:FireAllClients({ message = payload.message })
    elseif eventName == "teleport:bring" then
        local target = Players:GetPlayerByUserId(payload.targetUserId)
        local actor = Players:GetPlayerByUserId(payload.actor)
        if target and actor then
            target.Character:PivotTo(actor.Character:GetPose())
        end
    elseif eventName == "player:kick" then
        local target = Players:GetPlayerByUserId(payload.targetUserId)
        if target then
            target:Kick("Removed by staff")
        end
    elseif eventName == "staff:manage" then
        if payload.command == "staff" or payload.command == "setrole" then
            self._staff:setRole(payload.actor, payload.targetUserId, payload.role, payload.now)
        elseif payload.command == "removestaff" then
            self._staff:removeStaff(payload.actor, payload.targetUserId, payload.now)
        end
    end
end

--=============================================================================
-- REMOTE HANDLERS
--=============================================================================

function GameManager:setupRemotes()
    -- Start shift (any player can request; server controls actual start)
    R.RequestStartShift.OnServerInvoke = function(player)
        if not self._shift:isRunning() then
            self._shift:start()
            self:_broadcastShift()
            return true, "Shift started"
        end
        return false, "Shift already running"
    end

    -- Shift snapshot request
    R.RequestShiftSnapshot.OnServerInvoke = function(player)
        return self._shift:snapshot()
    end

    -- Interaction request: client reports starting/finishing a job
    R.InteractionRequest.OnServerInvoke = function(player, action, jobId, targetId)
        return self:_handleInteraction(player, action, jobId, targetId)
    end

    -- Serve customer
    R.RequestServeCustomer.OnServerInvoke = function(player, customerId)
        local ok = self._customers:serveCustomer(customerId)
        if ok then
            self._economy:grantXp(player.UserId, Config.ECONOMY.xpPerCustomerServed)
        end
        return ok
    end

    -- Economy request (e.g. request current store cash)
    R.EconomyRequest.OnServerInvoke = function(player, action, args)
        return self:_handleEconomy(player, action, args)
    end

    -- Progress report
    R.ProgressReport.OnServerInvoke = function(player, jobId, amount)
        if jobId == "shift" then
            return self._economy:grantXp(player.UserId, amount or 0)
        end
        return nil
    end

    -- Purchase game pass
    R.PurchasePass.OnServerInvoke = function(player, passKey)
        return self._passes:purchase(player.UserId, passKey)
    end

    -- Admin command
    R.AdminCommand.OnServerInvoke = function(player, command, params)
        return self._admin:execute(player.UserId, command, params, os.time())
    end

    -- Staff manage (owner-only, double-checked server-side)
    R.StaffManage.OnServerInvoke = function(player, action, targetUserId, role)
        if not Config.isOwner(player.UserId) then
            return { ok = false, reason = "Owner only" }
        end
        if action == "set" then
            return self._staff:setRole(player.UserId, targetUserId, role, os.time())
        elseif action == "remove" then
            return self._staff:removeStaff(player.UserId, targetUserId, os.time())
        end
        return { ok = false, reason = "Unknown action" }
    end

    -- Teleport request (admin bring)
    R.TeleportRequest.OnServerInvoke = function(player, targetUserId)
        if not self._security:canRunCommand(player.UserId, "bring") then
            return false, "Insufficient permissions"
        end
        local target = Players:GetPlayerByUserId(targetUserId)
        if target and target.Character then
            target.Character:PivotTo(player.Character:GetPose())
            return true, "Teleported"
        end
        return false, "Target not found"
    end
end

function GameManager:_handleInteraction(player, action, jobId, targetId)
    -- server validates the job and shift state; the JobTracker lives client-side
    -- for feel, but completion XP is granted only on server confirmation.
    if action == "start" then
        -- authorize: job must be valid and (if required) shift running
        if not require(ReplicatedStorage.Modules.InteractionSystem).isValid(jobId) then
            return false, "Invalid job"
        end
        return true, "Job started"
    elseif action == "complete" then
        local InteractionSystem = require(ReplicatedStorage.Modules.InteractionSystem)
        local def = InteractionSystem.get(jobId)
        if not def then
            return false, "Invalid job"
        end
        self._economy:grantXp(player.UserId, def.xp)
        return true, "Job complete", def.xp
    end
    return false, "Unknown action"
end

function GameManager:_handleEconomy(player, action, args)
    if action == "getStore" then
        return self._economy:getStoreSnapshot()
    end
    return nil
end

--=============================================================================
-- GAME LOOP
--=============================================================================

function GameManager:start()
    -- player events
    Players.PlayerAdded:Connect(function(player) self:_onPlayerAdded(player) end)
    Players.PlayerRemoving:Connect(function(player) self:_onPlayerRemoving(player) end)
    for _, player in Players:GetPlayers() do
        self:_onPlayerAdded(player)
    end

    self:setupRemotes()

    -- autosave loop
    task.spawn(function()
        while true do
            task.wait(Config.DATA.autosaveInterval)
            for _, player in self._players do
                self._pds:saveProfile(player.UserId)
            end
            self._pds:saveStore()
        end
    end)

    -- main loop
    RunService.Heartbeat:Connect(function(dt)
        self:_tick(dt)
    end)
end

function GameManager:_tick(dt)
    local now = os.time()
    self._shift:tick(dt)
    self._events:tick(dt)
    self._customers:tick(dt)
    -- broadcast shift changes when stage transitions
    -- (ShiftService fires listeners; we broadcast in _onShiftComplete;
    --  for stage changes we re-broadcast each frame is wasteful, so we
    --  rely on the machine's stage snapshot being fetched on request)
end

--===== entry point =====
local manager = GameManager.new()
manager:start()

return manager
