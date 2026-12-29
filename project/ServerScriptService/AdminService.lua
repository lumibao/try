--!strict
--[[
    AdminService.lua (ModuleScript)
    Handles privileged administrative commands. Every command is validated
    against the SecurityService permission policy and rate-limited. The Owner
    is the only actor who can manage staff.

    Commands are invoked from the AdminCommand remote (client -> server) or
    from the server-side command handler. Results are returned to the caller
    and broadcast where appropriate.

    This module is logic-only; the wiring (remote handlers) lives in the
    main GameManager Script.
--]]

local Config = require(game:GetService("ReplicatedStorage").Config.Config)
local SecurityService = require(script.Parent.SecurityService)

local AdminService = {}
AdminService.__index = AdminService

--- Create an admin service bound to a security service and an event-bus
--- function `dispatch(eventName, payload)` used to trigger shift/env actions.
function AdminService.new(securityService, dispatch)
    local self = setmetatable({
        _security = securityService,
        _dispatch = dispatch or function() end,
        _log = {},
    }, AdminService)
    return self
end

--- Execute a command. Returns { ok, reason, data }.
--- `params` is a table of command arguments. `now` is a timestamp.
function AdminService:execute(actorUserId: number, command: string, params, now: number)
    if type(command) ~= "string" then
        return { ok = false, reason = "Invalid command" }
    end
    -- permission check
    if not self._security:canRunCommand(actorUserId, command) then
        return { ok = false, reason = "Insufficient permissions" }
    end
    -- rate limit
    if not self._security:checkRateLimit(actorUserId, command, now) then
        return { ok = false, reason = "Rate limited" }
    end
    params = params or {}

    local result = self:_dispatchCommand(command, params, actorUserId, now)
    return result
end

function AdminService:_dispatchCommand(command, params, actor, now)
    local ok, reason, data = self:_run(command, params, actor, now)
    self:_log(actor, command, ok, reason, now)
    return { ok = ok, reason = reason, data = data }
end

function AdminService:_run(command, params, actor, now)
    if command == "startshift" then
        self._dispatch("shift:start")
        return true, "Shift started"
    elseif command == "endshift" then
        self._dispatch("shift:end")
        return true, "Shift ended"
    elseif command == "pause" then
        self._dispatch("shift:pause")
        return true, "Shift paused"
    elseif command == "resume" then
        self._dispatch("shift:resume")
        return true, "Shift resumed"
    elseif command == "settime" then
        if not SecurityService.validateNumber(params.minutes, 0, 24) then
            return false, "Invalid minutes"
        end
        self._dispatch("shift:settime", { minutes = params.minutes })
        return true, "Shift time set"
    elseif command == "weather" then
        if type(params.weather) ~= "string" then
            return false, "Invalid weather"
        end
        self._dispatch("env:weather", { weather = params.weather })
        return true, "Weather set"
    elseif command == "blackout" then
        local on = params.on
        if type(on) ~= "boolean" then
            return false, "Invalid state"
        end
        self._dispatch("env:blackout", { on = on })
        return true, "Blackout " .. (on and "on" or "off")
    elseif command == "event" then
        if type(params.eventName) ~= "string" then
            return false, "Invalid event name"
        end
        self._dispatch("event:force", { eventName = params.eventName })
        return true, "Event forced"
    elseif command == "spawncustomer" then
        self._dispatch("customer:spawn", params)
        return true, "Customer spawned"
    elseif command == "announce" then
        if not SecurityService.validateString(params.message, 200) then
            return false, "Invalid message"
        end
        self._dispatch("announce", { message = params.message })
        return true, "Announcement sent"
    elseif command == "bring" then
        if not SecurityService.validateNumber(params.targetUserId, 1) then
            return false, "Invalid target"
        end
        self._dispatch("teleport:bring", { targetUserId = params.targetUserId, actor = actor })
        return true, "Teleport requested"
    elseif command == "kick" then
        if not SecurityService.validateNumber(params.targetUserId, 1) then
            return false, "Invalid target"
        end
        self._dispatch("player:kick", { targetUserId = params.targetUserId })
        return true, "Kick requested"
    elseif command == "staff" or command == "setrole" or command == "removestaff" then
        -- staff management is delegated to StaffService via the dispatch bus
        self._dispatch("staff:manage", {
            command = command,
            targetUserId = params.targetUserId,
            role = params.role,
            actor = actor,
            now = now,
        })
        return true, "Staff management request processed"
    else
        return false, "Unknown command"
    end
end

function AdminService:_log(actor, command, ok, reason, now)
    table.insert(self._log, {
        actor = actor, command = command, ok = ok, reason = reason, time = now,
    })
    if #self._log > 200 then
        table.remove(self._log, 1)
    end
end

function AdminService:getLog(limit: number?)
    limit = limit or 50
    local out = {}
    local start = math.max(1, #self._log - limit + 1)
    for i = start, #self._log do
        table.insert(out, self._log[i])
    end
    return out
end

return AdminService
