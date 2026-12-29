--!strict
--[[
    EconomySystem.lua
    Pure-logic store economy: cash, payouts, and XP/level progression.
    No Roblox service calls -> unit-testable. The server EconomyService reads
    this and persists results via PlayerDataService.
--]]

local Config = require(script.Parent.Parent.Config.Config)
local Util = require(script.Parent.Parent.Shared.Util)

local EconomySystem = {}

--- A store economy holds the store's cash and a player's employee record.
--- Created fresh for testing; the server loads persisted values into it.
function EconomySystem.newStore(startCash: number?)
    local cash = startCash
    if cash == nil then
        cash = Config.ECONOMY.storeStartCash
    end
    return {
        cash = cash,
        reputation = 500, -- start mid-range
    }
end

--- Add Robux-value cash to the store. Clamps to maxStoreCash.
function EconomySystem.addCash(store, amount: number): boolean
    if amount == 0 then
        return true
    end
    local newCash = store.cash + amount
    if newCash > Config.ECONOMY.maxStoreCash then
        newCash = Config.ECONOMY.maxStoreCash
    end
    if newCash < 0 then
        return false
    end
    store.cash = newCash
    return true
end

--- Spend cash from the store (e.g. buying an upgrade). Fails if insufficient.
function EconomySystem.spendCash(store, amount: number): boolean
    if amount <= 0 then
        return false
    end
    if store.cash < amount then
        return false
    end
    store.cash -= amount
    return true
end

--- Compute the shift payout for a given player count. Pure function.
function EconomySystem.computeShiftPayout(playerCount: number): number
    if playerCount < 1 then
        playerCount = 1
    end
    return Config.ECONOMY.baseShiftPayout + (playerCount - 1) * Config.ECONOMY.bonusPerAdditionalPlayer
end

--- Apply a completed shift: grants payout to store cash and reputation change.
--- Returns { cash, reputation, payout }.
function EconomySystem.applyShift(store, playerCount: number, success: boolean)
    local payout = EconomySystem.computeShiftPayout(playerCount)
    EconomySystem.addCash(store, payout)
    if success then
        store.reputation = Util.clamp(store.reputation + Config.ECONOMY.repPerGoodShift, Config.ECONOMY.repMin, Config.ECONOMY.repMax)
    else
        store.reputation = Util.clamp(store.reputation + Config.ECONOMY.repPerBadShift, Config.ECONOMY.repMin, Config.ECONOMY.repMax)
    end
    return { cash = store.cash, reputation = store.reputation, payout = payout }
end

--=============================================================================
-- XP / LEVEL PROGRESSION
--=============================================================================

--- Create a fresh employee progression record.
function EconomySystem.newProgression()
    return {
        xp = 0,
        level = 1,
    }
end

--- XP required to REACH `level` (cumulative). Level 1 needs 0.
function EconomySystem.xpForLevel(level: number): number
    return Config.ECONOMY.xpForLevel(level)
end

--- Total XP needed to advance from the current level to the next.
function EconomySystem.xpForNextLevel(progression)
    return EconomySystem.xpForLevel(progression.level + 1) - EconomySystem.xpForLevel(progression.level)
end

--- Add XP and resolve level-ups. Returns { xp, level, leveledUp, levelsGained }.
function EconomySystem.addXp(progression, amount: number)
    if amount <= 0 then
        return { xp = progression.xp, level = progression.level, leveledUp = false, levelsGained = 0 }
    end
    progression.xp += amount
    local levelsGained = 0
    -- resolve all pending level-ups
    while progression.xp >= EconomySystem.xpForLevel(progression.level + 1) do
        progression.level += 1
        levelsGained += 1
    end
    return {
        xp = progression.xp,
        level = progression.level,
        leveledUp = levelsGained > 0,
        levelsGained = levelsGained,
    }
end

--- Fractional progress (0..1) toward the next level.
function EconomySystem.levelProgress(progression): number
    local current = EconomySystem.xpForLevel(progression.level)
    local needed = EconomySystem.xpForLevel(progression.level + 1)
    if needed <= current then
        return 1
    end
    return Util.clamp((progression.xp - current) / (needed - current), 0, 1)
end

return EconomySystem
