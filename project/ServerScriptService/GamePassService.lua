--!strict
--[[
    GamePassService.lua (ModuleScript)
    Handles Game Pass purchases and server-side ownership verification.

    Purchases flow through Roblox MarketplaceService. The server, not the
    client, owns the ownership state. A pass is considered OWNED only after
    MarketplaceService reports success AND the UserRecords service confirms
    the pass for the current UserId in THIS experience.

    Game Pass IDs default to 0 (placeholder) in Config. Until the Owner sets
    real IDs in Studio, purchases are rejected with a clear configuration
    error rather than silently succeeding.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local Config = require(ReplicatedStorage.Config.Config)
local SecurityService = require(script.Parent.SecurityService)

local GamePassService = {}
GamePassService.__index = GamePassService

--- Create a game pass service bound to a profile-mutation callback
--- `onPassOwned(userId, passKey)` so the economy can grant cosmetics.
function GamePassService.new(onPassOwned)
    local self = setmetatable({
        _onPassOwned = onPassOwned or function() end,
    }, GamePassService)
    return self
end

--- Whether a pass key has a real (non-zero) id configured.
function GamePassService:isConfigured(passKey: string): boolean
    local pass = Config.GAME_PASSES[passKey]
    return pass ~= nil and pass.id ~= nil and pass.id > 0
end

--- Returns the sanitized list of passes for the shop UI.
function GamePassService:getShopList()
    local out = {}
    for key, pass in Config.GAME_PASSES do
        table.insert(out, {
            key = key,
            title = pass.title,
            priceRobux = pass.priceRobux,
            configured = pass.id > 0,
            benefits = pass.benefits,
        })
    end
    return out
end

--- Whether a userId owns a pass (server-verified via UserRecords).
function GamePassService:owns(userId: number, passKey: string): boolean
    local pass = Config.GAME_PASSES[passKey]
    if not pass then
        return false
    end
    if pass.id <= 0 then
        return false
    end
    local ok, owned = pcall(function()
        local info = MarketplaceService:GetUserGamePassOwnership(userId, pass.id)
        return info
    end)
    return ok and owned == true
end

--- Attempt to purchase a pass. Returns { ok, reason, owned }.
function GamePassService:purchase(userId: number, passKey: string)
    local pass = Config.GAME_PASSES[passKey]
    if not pass then
        return { ok = false, reason = "Unknown pass" }
    end
    if pass.id <= 0 then
        return { ok = false, reason = "Game Pass ID not configured (set in Studio)" }
    end
    local promptResult
    local ok = pcall(function()
        promptResult = MarketplaceService:PromptGamePassPurchase(userId, pass.id, pass.priceRobux)
    end)
    if not ok then
        return { ok = false, reason = "Purchase prompt failed" }
    end
    if promptResult ~= "Success" then
        -- user cancelled or purchase failed
        return { ok = false, reason = "Purchase cancelled or failed" }
    end
    -- verify ownership server-side before granting anything
    local owned = self:owns(userId, passKey)
    if not owned then
        return { ok = false, reason = "Ownership verification failed" }
    end
    -- grant benefits via the callback (server-authoritative)
    self._onPassOwned(userId, passKey)
    return { ok = true, reason = "Purchased", owned = true }
end

--- Apply cosmetic benefits for an owned pass to a profile. Pure-ish: mutates
--- the profile's cosmetics/gamePasses tables.
function GamePassService.applyBenefits(profile, passKey: string)
    local pass = Config.GAME_PASSES[passKey]
    if not pass then
        return
    end
    profile.gamePasses[passKey] = true
    -- map each benefit to a cosmetic unlock id
    for i, benefit in ipairs(pass.benefits) do
        profile.cosmetics[string.format("%s_%s", passKey, i)] = true
    end
end

return GamePassService
