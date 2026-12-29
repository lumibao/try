--!strict
--[[
    EconomyService.lua (ModuleScript)
    Server-authoritative economy: owns the shared store economy and each
    player's progression. Validates and applies all economic transactions.
    The client never mutates economy state directly.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local EconomySystem = require(ReplicatedStorage.Modules.EconomySystem)

local EconomyService = {}
EconomyService.__index = EconomyService

--- Create an economy service bound to a PlayerDataService (for persistence).
function EconomyService.new(playerDataService)
    local self = setmetatable({
        _pds = playerDataService,
        _store = EconomySystem.newStore(),
    }, EconomyService)
    -- hydrate store from persistence
    local storeSnap = self._pds:loadStore()
    self._store.cash = storeSnap.cash
    self._store.reputation = storeSnap.reputation
    return self
end

function EconomyService:getStore()
    return self._store
end

function EconomyService:getStoreSnapshot()
    return {
        cash = self._store.cash,
        reputation = self._store.reputation,
    }
end

--- Add cash to the store and persist. Validates amount.
function EconomyService:addStoreCash(amount: number): boolean
    if type(amount) ~= "number" or amount <= 0 then
        return false
    end
    local ok = EconomySystem.addCash(self._store, amount)
    if ok then
        self._pds:saveStore()
    end
    return ok
end

--- Spend store cash (e.g. upgrade) and persist.
function EconomyService:spendStoreCash(amount: number): boolean
    if type(amount) ~= "number" or amount <= 0 then
        return false
    end
    local ok = EconomySystem.spendCash(self._store, amount)
    if ok then
        self._pds:saveStore()
    end
    return ok
end

--- Apply a completed shift (payout + reputation) and persist.
function EconomyService:applyShift(playerCount: number, success: boolean)
    local result = EconomySystem.applyShift(self._store, playerCount, success)
    self._pds:saveStore()
    return result
end

--- Get a player's progression profile (loaded + cached).
function EconomyService:getProfile(userId: number)
    return self._pds:loadProfile(userId)
end

--- Grant XP to a player and resolve level-ups. Persists.
function EconomyService:grantXp(userId: number, amount: number)
    if type(amount) ~= "number" or amount <= 0 then
        return nil
    end
    local profile = self._pds:loadProfile(userId)
    local result = EconomySystem.addXp(profile, amount)
    self._pds:saveProfile(userId)
    return result
end

--- Grant a store upgrade (purchase) if the player has enough cash.
function EconomyService:purchaseUpgrade(userId: number, upgradeId: string, cost: number): boolean
    if type(cost) ~= "number" or cost <= 0 then
        return false
    end
    local profile = self._pds:loadProfile(userId)
    -- player cash is the store cash in this shared-economy model; upgrades
    -- are paid from the store's cash pool and benefit all staff.
    if self._store.cash < cost then
        return false
    end
    EconomySystem.spendCash(self._store, cost)
    profile.storeUpgrades[upgradeId] = true
    self._pds:saveStore()
    self._pds:saveProfile(userId)
    return true
end

--- Mark a collectible discovered (story/mystery). Persists.
function EconomyService:discoverCollectible(userId: number, collectibleId: string): boolean
    local profile = self._pds:loadProfile(userId)
    if profile.collectibles[collectibleId] then
        return false
    end
    profile.collectibles[collectibleId] = true
    self._pds:saveProfile(userId)
    return true
end

--- Unlock an achievement. Persists. Returns true if newly unlocked.
function EconomyService:unlockAchievement(userId: number, achievementId: string): boolean
    local profile = self._pds:loadProfile(userId)
    if profile.achievements[achievementId] then
        return false
    end
    profile.achievements[achievementId] = true
    self._pds:saveProfile(userId)
    return true
end

return EconomyService
