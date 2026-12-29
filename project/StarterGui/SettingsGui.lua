--!strict
--[[
    SettingsGui.lua (LocalScript)
    Client-side settings screen: audio volumes and input method display.
    Volume changes are sent to the server to persist in the player profile.

    Placement: StarterGui -> SettingsGui
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local GuiBuilder = require(ReplicatedStorage.Modules.GuiBuilder)
local RemoteRegistry = require(game.ServerScriptService.RemoteRegistry)
local R = RemoteRegistry

local SettingsGui = {}
SettingsGui.__index = SettingsGui

function SettingsGui.new()
    local self = setmetatable({
        _player = Players.LocalPlayer,
        _gui = nil,
        _volumes = {
            master = Config.AUDIO.masterVolume,
            sfx = Config.AUDIO.sfxVolume,
            music = Config.AUDIO.musicVolume,
        },
    }, SettingsGui)
    return self
end

function SettingsGui:_build()
    if self._gui then
        return
    end
    local gui = Instance.new("ScreenGui")
    gui.Name = "Settings"
    gui.ResetOnSpawn = false
    gui.Parent = self._player:WaitForChild("PlayerGui")

    local screen = Instance.new("Frame")
    screen.Name = "SettingsScreen"
    screen.Size = UDim2.fromOffset(360, 280)
    screen.BackgroundColor3 = Config.UI_THEME.panel
    screen.BorderSizePixel = 0
    screen.AnchorPoint = Vector2.new(0.5, 0.5)
    screen.Position = UDim2.fromScale(0.5, 0.5)
    screen.Parent = gui

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.Text = "SETTINGS"
    title.Font = Enum.Font.Gotham
    title.TextSize = 22
    title.TextColor3 = Config.UI_THEME.accent
    title.BackgroundTransparency = 1
    title.Size = UDim2.fromOffset(360, 30)
    title.Position = UDim2.fromOffset(0, 15)
    title.Parent = screen

    local labels = { "Master Volume", "SFX Volume", "Music Volume" }
    local keys = { "master", "sfx", "music" }
    for i, key in ipairs(keys) do
        local label = Instance.new("TextLabel")
        label.Name = "Label" .. key
        label.Text = labels[i]
        label.Font = Enum.Font.Gotham
        label.TextSize = 14
        label.TextColor3 = Config.UI_THEME.text
        label.BackgroundTransparency = 1
        label.Size = UDim2.fromOffset(200, 24)
        label.Position = UDim2.fromOffset(20, 60 + i * 40)
        label.Parent = screen

        local bar = Instance.new("Frame")
        bar.Name = "Bar" .. key
        bar.Size = UDim2.fromOffset(280, 14)
        bar.Position = UDim2.fromOffset(20, 80 + i * 40)
        bar.BackgroundColor3 = Color3.fromRGB(40, 52, 72)
        bar.BorderSizePixel = 0
        bar.Parent = screen

        local fill = Instance.new("Frame")
        fill.Name = "Fill" .. key
        fill.Size = UDim2.fromScale(self._volumes[key], 1)
        fill.BackgroundColor3 = Config.UI_THEME.accent
        fill.BorderSizePixel = 0
        fill.Parent = bar

        -- tap on the bar to set volume
        local function setVolume(frac)
            self._volumes[key] = Util.clamp(frac, 0, 1)
            fill.Size = UDim2.fromScale(self._volumes[key], 1)
            R.ProgressReport:FireServer("settings", { key = key, value = self._volumes[key] })
        end
        bar.MouseButton1Click:Connect(function(mouse)
            local x = (mouse.Position.X.Scale)
            setVolume(x)
        end)
        bar.TouchTap:Connect(function(touch)
            setVolume(touch.Position.X.Scale)
        end)
    end

    self._gui = gui
end

function SettingsGui:show()
    self:_build()
end

return SettingsGui
