--!strict
--[[
    AdminGui.lua (LocalScript)
    Client-side admin control center. Only builds and enables the dashboard
    for players the server confirms are Owner or staff. Every command is
    sent to the server via the AdminCommand remote; the client never
    authorizes anything.

    Placement: StarterGui -> AdminGui
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config.Config)
local GuiBuilder = require(ReplicatedStorage.Modules.GuiBuilder)
local RemoteRegistry = require(game.ServerScriptService.RemoteRegistry)
local R = RemoteRegistry

local AdminGui = {}
AdminGui.__index = AdminGui

function AdminGui.new()
    local self = setmetatable({
        _player = Players.LocalPlayer,
        _isStaff = false,
        _isOwner = false,
        _dashboard = nil,
    }, AdminGui)
    return self
end

function AdminGui:_enable()
    if self._dashboard then
        return
    end
    self._dashboard = GuiBuilder.buildAdminDashboard(self._player)
    -- wire command buttons
    local screen = self._dashboard:FindFirstChild("AdminScreen")
    if not screen then
        return
    end
    local commands = { "startshift", "endshift", "pause", "resume", "weather", "blackout", "announce", "spawncustomer" }
    for _, cmd in commands do
        local btn = screen:FindFirstChild("Cmd" .. cmd)
        if btn then
            local handler = function()
                R.AdminCommand:InvokeServer(cmd, {})
            end
            btn.MouseButton1Click:Connect(handler)
            btn.TouchTap:Connect(handler)
        end
    end
end

function AdminGui:_onProfile(data)
    self._isOwner = data.isOwner == true
    self._isStaff = data.isStaff == true or self._isOwner
    if self._isStaff then
        self:_enable()
    end
end

function AdminGui:start()
    local playerGui = self._player:WaitForChild("PlayerGui")
    R.RequestProfile.OnClientEvent:Connect(function(data)
        self:_onProfile(data)
    end)
end

local admin = AdminGui.new()
admin:start()

return admin
