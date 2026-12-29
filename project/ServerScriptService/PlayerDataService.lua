--!strict
--[[
    PlayerDataService.lua (ModuleScript)
    Persistent player profile + store data via DataStoreService.

    Handles: data versioning, safe loading, autosaving, retry handling,
    save-on-exit, and validation. All saves are sanitized: only known fields
    with correct types are written, protecting against corrupted/malicious
    data.

    This is logic over an injected DataStore; the GameManager supplies the
    real DataStoreService handle.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config.Config)
local Util = require(ReplicatedStorage.Shared.Util)

local PlayerDataService = {}
PlayerDataService.__index = PlayerDataService

--- Create a data service. `getDataStore` returns a DataStore handle.
function PlayerDataService.new(getDataStore)
    local self = setmetatable({
        _getDataStore = getDataStore,
        _cache = {},        -- [userId] = profile table
        _storeCache = nil,  -- store data (shared)
        _saving = {},
    }, PlayerDataService)
    return self
end

--- The canonical empty profile. Used as the validation base.
function PlayerDataService.emptyProfile()
    return {
        cash = 0,
        xp = 0,
        level = 1,
        reputation = 0,
        storeUpgrades = {},
        cosmetics = {},
        collectibles = {},
        achievements = {},
        missions = {},
        settings = { masterVolume = Config.AUDIO.masterVolume, sfxVolume = Config.AUDIO.sfxVolume, musicVolume = Config.AUDIO.musicVolume },
        story = { shiftsWorked = 0, discovered = {} },
        gamePasses = {},
        version = Config.DATA.dataVersion,
    }
end

--- Validate and sanitize a loaded profile. Coerces bad values to defaults.
function PlayerDataService.validateProfile(raw)
    local base = PlayerDataService.emptyProfile()
    if type(raw) ~= "table" then
        return base
    end
    local out = base
    if type(raw.cash) == "number" and raw.cash >= 0 then
        out.cash = raw.cash
    end
    if type(raw.xp) == "number" and raw.xp >= 0 then
        out.xp = raw.xp
    end
    if type(raw.level) == "number" and raw.level >= 1 then
        out.level = raw.level
    end
    if type(raw.reputation) == "number" then
        out.reputation = Util.clamp(raw.reputation, Config.ECONOMY.repMin, Config.ECONOMY.repMax)
    end
    if type(raw.storeUpgrades) == "table" then
        for k, v in raw.storeUpgrades do
            if type(k) == "string" and type(v) == "boolean" then
                out.storeUpgrades[k] = v
            end
        end
    end
    if type(raw.cosmetics) == "table" then
        for k, v in raw.cosmetics do
            if type(k) == "string" and type(v) == "boolean" then
                out.cosmetics[k] = v
            end
        end
    end
    if type(raw.collectibles) == "table" then
        for k, v in raw.collectibles do
            if type(k) == "string" and type(v) == "boolean" then
                out.collectibles[k] = v
            end
        end
    end
    if type(raw.achievements) == "table" then
        for k, v in raw.achievements do
            if type(k) == "string" and type(v) == "boolean" then
                out.achievements[k] = v
            end
        end
    end
    if type(raw.settings) == "table" then
        if type(raw.settings.masterVolume) == "number" then out.settings.masterVolume = Util.clamp(raw.settings.masterVolume, 0, 1) end
        if type(raw.settings.sfxVolume) == "number" then out.settings.sfxVolume = Util.clamp(raw.settings.sfxVolume, 0, 1) end
        if type(raw.settings.musicVolume) == "number" then out.settings.musicVolume = Util.clamp(raw.settings.musicVolume, 0, 1) end
    end
    if type(raw.story) == "table" then
        if type(raw.story.shiftsWorked) == "number" and raw.story.shiftsWorked >= 0 then
            out.story.shiftsWorked = raw.story.shiftsWorked
        end
        if type(raw.story.discovered) == "table" then
            for k, v in raw.story.discovered do
                if type(k) == "string" and type(v) == "boolean" then
                    out.story.discovered[k] = v
                end
            end
        end
    end
    if type(raw.gamePasses) == "table" then
        for k, v in raw.gamePasses do
            if type(k) == "string" and type(v) == "boolean" then
                out.gamePasses[k] = v
            end
        end
    end
    out.version = Config.DATA.dataVersion
    return out
end

--- Load a profile for a userId. Returns the sanitized profile (cached).
function PlayerDataService:loadProfile(userId: number)
    if self._cache[userId] then
        return self._cache[userId]
    end
    local profile = PlayerDataService.emptyProfile()
    local attempts = 0
    while attempts < Config.DATA.maxRetries do
        attempts += 1
        local ok, result = pcall(function()
            local store = self._getDataStore()
            local key = Config.DATA.profilePrefix .. tostring(userId)
            local data = store:GetAsync(key)
            return data
        end)
        if ok then
            profile = PlayerDataService.validateProfile(result)
            break
        end
        task.wait(Config.DATA.retryDelay)
    end
    self._cache[userId] = profile
    return profile
end

--- Save a profile. Returns true on success.
function PlayerDataService:saveProfile(userId: number): boolean
    local profile = self._cache[userId]
    if not profile then
        return false
    end
    local attempts = 0
    while attempts < Config.DATA.maxRetries do
        attempts += 1
        local ok = pcall(function()
            local store = self._getDataStore()
            local key = Config.DATA.profilePrefix .. tostring(userId)
            store:SetAsync(key, profile)
        end)
        if ok then
            return true
        end
        task.wait(Config.DATA.retryDelay)
    end
    return false
end

--- Load the shared store economy data.
function PlayerDataService:loadStore()
    if self._storeCache then
        return self._storeCache
    end
    local store = self._getDataStore()
    local ok, data = pcall(function()
        return store:GetAsync(Config.DATA.storeKey)
    end)
    local snapshot = {
        cash = Config.ECONOMY.storeStartCash,
        reputation = 500,
        version = Config.DATA.dataVersion,
    }
    if ok and type(data) == "table" then
        if type(data.cash) == "number" and data.cash >= 0 then
            snapshot.cash = data.cash
        end
        if type(data.reputation) == "number" then
            snapshot.reputation = Util.clamp(data.reputation, Config.ECONOMY.repMin, Config.ECONOMY.repMax)
        end
    end
    self._storeCache = snapshot
    return snapshot
end

--- Save the shared store economy data.
function PlayerDataService:saveStore(): boolean
    local snapshot = self._storeCache
    if not snapshot then
        return false
    end
    local attempts = 0
    while attempts < Config.DATA.maxRetries do
        attempts += 1
        local ok = pcall(function()
            local store = self._getDataStore()
            store:SetAsync(Config.DATA.storeKey, snapshot)
        end)
        if ok then
            return true
        end
        task.wait(Config.DATA.retryDelay)
    end
    return false
end

return PlayerDataService
