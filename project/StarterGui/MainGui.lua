--!strict
--[[
    MainGui.lua (LocalScript)
    Client GUI entry point. Builds the HUD and screens, wires them to the
    server via remotes, and updates display state from server snapshots.

    Placement: StarterGui -> MainGui
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local GuiBuilder = require(ReplicatedStorage.Modules.GuiBuilder)
local RemoteRegistry = require(game.ServerScriptService.RemoteRegistry)
local R = RemoteRegistry

local MainGui = {}
MainGui.__index = MainGui

function MainGui.new()
    local self = setmetatable({
        _player = Players.LocalPlayer,
        _hud = nil,
        _snapshot = nil,
    }, MainGui)
    return self
end

function MainGui:_setupHUD()
    local playerGui = self._player:WaitForChild("PlayerGui")
    self._hud = GuiBuilder.buildHUD(self._player)
    -- wire shift state updates
    R.ShiftStateChanged.OnClientEvent:Connect(function(snapshot)
        self:_updateShift(snapshot)
    end)
    -- wire announcements
    R.Announcement.OnClientEvent:Connect(function(payload)
        self:_showAnnouncement(payload.message)
    end)
end

function MainGui:_updateShift(snapshot)
    if not self._hud or not snapshot then
        return
    end
    self._hud.stageName.Text = snapshot.stageName or "None"
    self._hud.clockText.Text = Util.formatTime(snapshot.stageRemaining or 0)
end

function MainGui:_showAnnouncement(message)
    if not self._hud then
        return
    end
    self._hud.prompt.Text = message
    task.delay(3, function()
        if self._hud then
            self._hud.prompt.Text = ""
        end
    end)
end

function MainGui:_onProfile(data)
    self._snapshot = data
    if not self._hud then
        return
    end
    -- update cash
    if data.store then
        self._hud.cashValue.Text = Util.formatRobux(data.store.cash)
    end
    -- update level/xp
    if data.profile then
        self._hud.levelLabel.Text = "Lv. " .. tostring(data.profile.level)
        -- xp fill is a visual; we'd set UDim2 scale here from EconomySystem
    end
end

function MainGui:_setupProfileRemote()
    -- The server invokes RequestProfile on the client to deliver the snapshot.
    R.RequestProfile.OnClientEvent:Connect(function(data)
        self:_onProfile(data)
    end)
    -- Also allow the client to request a fresh snapshot
    R.RequestProfile.OnClientInvoke = function()
        return self._snapshot
    end
end

function MainGui:start()
    -- wait for character/PlayerGui
    local playerGui = self._player:WaitForChild("PlayerGui")
    self:_setupHUD()
    self:_setupProfileRemote()

    -- build menu screens
    GuiBuilder.buildLoadingScreen(self._player)
    GuiBuilder.buildMainMenu(self._player)

    -- request initial snapshot
    task.spawn(function()
        R.RequestShiftSnapshot:InvokeServer()
    end)
end

local gui = MainGui.new()
gui:start()

return gui
