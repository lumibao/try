--!strict
--[[
    SecurityService.lua (ModuleScript)
    Server-authoritative permission and validation helpers.

    Centralizes:
    - Owner verification.
    - Staff role resolution against the live server staff table.
    - Command permission checks (with rate limiting).
    - Generic remote input validation (type/range checks).

    All privileged operations MUST route through these helpers so that the
    security policy lives in one place.
--]]

local Config = require(game:GetService("ReplicatedStorage").Config.Config)

local SecurityService = {}
SecurityService.__index = SecurityService

--- Create a security service bound to a staff-table getter.
--- The staff table maps userId -> role string and is owned by StaffService.
function SecurityService.new(getStaffTable)
    local self = setmetatable({
        _getStaffTable = getStaffTable or function() return {} end,
        _lastCommand = {}, -- [userId][command] = timestamp
    }, SecurityService)
    return self
end

--- Returns true if the userId is the Owner.
function SecurityService:isOwner(userId: number): boolean
    return Config.isOwner(userId)
end

--- Resolve the role level for a userId (Owner is always OWNER level).
function SecurityService:getLevel(userId: number): number?
    return Config.roleLevel(userId, self._getStaffTable())
end

--- Returns the role string for a userId, or nil.
function SecurityService:getRole(userId: number): string?
    if self:isOwner(userId) then
        return "OWNER"
    end
    return self._getStaffTable()[userId]
end

--- True if the userId has at least the required role level.
function SecurityService:hasPermission(userId: number, requiredLevel: number): boolean
    return Config.hasPermission(userId, requiredLevel, self._getStaffTable())
end

--- True if the userId can run a specific command (by name).
function SecurityService:canRunCommand(userId: number, command: string): boolean
    local required = Config.COMMAND_PERMISSIONS[command]
    if not required then
        return false
    end
    return self:hasPermission(userId, required)
end

--- Rate-limit check for a command. Returns true if the call is allowed (not
--- too soon), false if it should be rejected. Uses a per-user, per-command
--- minimum interval.
function SecurityService:checkRateLimit(userId: number, command: string, now: number): boolean
    local key = tostring(userId) .. ":" .. command
    local last = self._lastCommand[key]
    if last and (now - last) < Config.COMMAND_RATE_LIMIT then
        return false
    end
    self._lastCommand[key] = now
    return true
end

--- Validate a player-supplied numeric value against optional min/max.
function SecurityService.validateNumber(value, min: number?, max: number?): boolean
    if type(value) ~= "number" then
        return false
    end
    if math.type(value) ~= "number" then
        return false
    end
    if min ~= nil and value < min then
        return false
    end
    if max ~= nil and value > max then
        return false
    end
    return true
end

--- Validate a player-supplied string: non-empty, within length bounds, and
--- matches an allowed character set (printable ASCII).
function SecurityService.validateString(value, maxLength: number?): boolean
    if type(value) ~= "string" then
        return false
    end
    if #value == 0 then
        return false
    end
    if maxLength and #value > maxLength then
        return false
    end
    -- allow letters, digits, spaces, and common punctuation only
    if not value:match("^[%w %.,!?'%-_/%+=@#%%]*$") then
        return false
    end
    return true
end

--- Validate a role string is one of the known roles.
function SecurityService.validateRole(role: any): boolean
    return type(role) == "string" and Config.ROLE_LEVELS[role] ~= nil
end

return SecurityService
