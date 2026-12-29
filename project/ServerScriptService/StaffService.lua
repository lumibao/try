--!strict
--[[
    StaffService.lua (ModuleScript)
    Server-authoritative staff permission records.

    The Owner (UserId 2486653722) is always present at OWNER level and cannot
    be removed or demoted. All other staff are explicitly registered by the
    Owner. Records live only on the server (ServerStorage/StaffData) and are
    never replicated to clients beyond a read-only, sanitized view for the
    admin dashboard.

    This module is pure table logic over an in-memory record; the server
    Persistence layer (PlayerDataService) handles saving to DataStore.
--]]

local Config = require(game:GetService("ReplicatedStorage").Config.Config)
local SecurityService = require(script.Parent.SecurityService)

-- local helper (avoid requiring Util to keep dependencies minimal)
local function Util_clone(t)
    local o = {}
    for k, v in t do o[k] = v end
    return o
end

local StaffService = {}
StaffService.__index = StaffService

--- Create a staff service. `loadRecords` should return the persisted
--- { [userId] = role } table (or nil for a fresh start).
function StaffService.new(loadRecords)
    local self = setmetatable({
        _records = {}, -- [userId] = role
        _log = {},     -- administrative action log (capped)
        _maxLog = 200,
    }, StaffService)
    local loaded = loadRecords and loadRecords() or nil
    if type(loaded) == "table" then
        for userId, role in loaded do
            if type(userId) == "number" and SecurityService.validateRole(role) then
                self._records[userId] = role
            end
        end
    end
    return self
end

--- The full staff table (Owner included). Used by SecurityService.
function StaffService:getStaffTable()
    local t = Util_clone(self._records)
    t[Config.OWNER_USER_ID] = "OWNER"
    return t
end

--- Returns the role for a userId, or nil. Owner always returns "OWNER".
function StaffService:getRole(userId: number): string?
    if Config.isOwner(userId) then
        return "OWNER"
    end
    return self._records[userId]
end

--- True if the userId is staff (Owner or registered).
function StaffService:isStaff(userId: number): boolean
    return self:getRole(userId) ~= nil
end

--- Add or update a staff member. Owner-only. Returns success + reason.
function StaffService:setRole(actorUserId: number, targetUserId: number, role: string, now: number)
    if not Config.isOwner(actorUserId) then
        return false, "Only the Owner can manage staff"
    end
    if type(targetUserId) ~= "number" or targetUserId <= 0 then
        return false, "Invalid target UserId"
    end
    if not SecurityService.validateRole(role) then
        return false, "Invalid role"
    end
    if Config.isOwner(targetUserId) then
        -- Owner role is immutable; re-affirming is a no-op but allowed.
        if role ~= "OWNER" then
            return false, "The Owner role cannot be changed"
        end
        self:_logAction(actorUserId, "reaffirm-owner", targetUserId, now)
        return true
    end
    local previous = self._records[targetUserId]
    self._records[targetUserId] = role
    self:_logAction(actorUserId, previous and "update-role" or "add-staff", targetUserId, now, role)
    return true
end

--- Remove a staff member. Owner-only. The Owner cannot be removed.
function StaffService:removeStaff(actorUserId: number, targetUserId: number, now: number)
    if not Config.isOwner(actorUserId) then
        return false, "Only the Owner can manage staff"
    end
    if Config.isOwner(targetUserId) then
        return false, "The Owner cannot be removed"
    end
    if self._records[targetUserId] == nil then
        return false, "User is not staff"
    end
    local previous = self._records[targetUserId]
    self._records[targetUserId] = nil
    self:_logAction(actorUserId, "remove-staff", targetUserId, now, previous)
    return true
end

--- Sanitized list of staff for the admin dashboard (no internal fields).
function StaffService:listStaff()
    local out = {}
    -- Owner first
    table.insert(out, {
        userId = Config.OWNER_USER_ID,
        role = "OWNER",
        roleLabel = Config.ROLE_LABELS.OWNER,
    })
    for userId, role in self._records do
        table.insert(out, {
            userId = userId,
            role = role,
            roleLabel = Config.ROLE_LABELS[role] or role,
        })
    end
    table.sort(out, function(a, b)
        return Config.ROLE_LEVELS[a.role] > Config.ROLE_LEVELS[b.role]
    end)
    return out
end

--- Recent administrative action log (sanitized).
function StaffService:getLog(limit: number?)
    limit = limit or 50
    local out = {}
    local start = math.max(1, #self._log - limit + 1)
    for i = start, #self._log do
        table.insert(out, self._log[i])
    end
    return out
end

function StaffService:_logAction(actor, action, target, now, detail)
    table.insert(self._log, {
        actor = actor,
        action = action,
        target = target,
        detail = detail,
        time = now,
    })
    if #self._log > self._maxLog then
        table.remove(self._log, 1)
    end
end

--- Serialize records for persistence.
function StaffService:serialize()
    local out = {}
    for userId, role in self._records do
        out[userId] = role
    end
    return out
end

return StaffService
