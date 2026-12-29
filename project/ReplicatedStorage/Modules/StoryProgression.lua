--!strict
--[[
    StoryProgression.lua
    Pure-logic progressive story unlocking for THE LAST EMPLOYEE.
    Tracks shifts worked and which clues have been discovered. No Roblox
    service calls -> testable.
--]]

local Config = require(script.Parent.Parent.Config.Config)
local Util = require(script.Parent.Parent.Shared.Util)

local StoryProgression = {}
StoryProgression.__index = StoryProgression

--- Create a fresh story progression record.
function StoryProgression.new(shiftsWorked: number?)
    local self = setmetatable({
        shiftsWorked = shiftsWorked or 0,
        discovered = {}, -- [clueId] = true
    }, StoryProgression)
    return self
end

--- Record a completed shift. Returns the new shift count.
function StoryProgression:recordShift()
    self.shiftsWorked += 1
    return self.shiftsWorked
end

--- Whether a clue is eligible to be discovered given shifts worked.
function StoryProgression:isClueEligible(clueId: string): boolean
    local minShifts = Config.STORY.clueUnlockShifts[clueId]
    if not minShifts then
        return false
    end
    return self.shiftsWorked >= minShifts
end

--- Whether a clue has already been discovered.
function StoryProgression:hasDiscovered(clueId: string): boolean
    return self.discovered[clueId] == true
end

--- Discover a clue if eligible. Returns false if not eligible or already found.
function StoryProgression:discover(clueId: string): boolean
    if not self:isClueEligible(clueId) then
        return false, "Clue not yet eligible"
    end
    if self:hasDiscovered(clueId) then
        return false, "Already discovered"
    end
    self.discovered[clueId] = true
    return true
end

--- List of all clue ids.
function StoryProgression:allClues()
    local out = {}
    for _, clueId in ipairs(Config.STORY.clues) do
        table.insert(out, clueId)
    end
    return out
end

--- Clue ids that are eligible but not yet discovered (the "next" discoveries).
function StoryProgression:availableClues()
    local out = {}
    for _, clueId in ipairs(Config.STORY.clues) do
        if self:isClueEligible(clueId) and not self:hasDiscovered(clueId) then
            table.insert(out, clueId)
        end
    end
    return out
end

--- Fraction of the story completed (0..1).
function StoryProgression:progress(): number
    local total = #Config.STORY.clues
    if total == 0 then
        return 0
    end
    local count = 0
    for _, clueId in ipairs(Config.STORY.clues) do
        if self.discovered[clueId] then
            count += 1
        end
    end
    return count / total
end

--- Whether the entire story has been completed.
function StoryProgression:isComplete(): boolean
    return self:progress() >= 1
end

--- Snapshot for persistence/network.
function StoryProgression:snapshot()
    local disc = {}
    for k, v in self.discovered do
        disc[k] = v
    end
    return {
        shiftsWorked = self.shiftsWorked,
        discovered = disc,
    }
end

--- Load a snapshot (validated). Returns a fresh record.
function StoryProgression.load(snapshot)
    local record = StoryProgression.new(snapshot.shiftsWorked or 0)
    if type(snapshot.discovered) == "table" then
        for k, v in snapshot.discovered do
            if type(k) == "string" and type(v) == "boolean" then
                record.discovered[k] = v
            end
        end
    end
    return record
end

return StoryProgression
