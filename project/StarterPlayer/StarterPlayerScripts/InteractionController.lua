--!strict
--[[
    InteractionController.lua (LocalScript)
    Client-side interaction prompt + job progress. Detects nearby
    interactables (shared with PlayerController), shows a prompt, and drives
    the InteractionRequest remote. Tracks local job progress for feel; the
    server remains authoritative for XP and completion.

    Placement: StarterPlayer -> StarterPlayerScripts -> InteractionController
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Config.Config)
local RemoteRegistry = require(game.ServerScriptService.RemoteRegistry)
local R = RemoteRegistry

local InteractionController = {}
InteractionController.__index = InteractionController

local INTERACTION_RANGE = 6
local INTERACT_KEY = Enum.PlayerAction.Jump

function InteractionController.new()
    local self = setmetatable({
        _player = Players.LocalPlayer,
        _character = nil,
        _activeJob = nil,
        _promptGui = nil,
    }, InteractionController)
    return self
end

function InteractionController:_getRoot()
    local char = self._player.Character
    if not char then
        return nil
    end
    return char:FindFirstChild("HumanoidRootPart")
end

function InteractionController:_findTarget()
    local root = self:_getRoot()
    if not root then
        return nil
    end
    local world = game.Workspace:FindFirstChild("OpenLateWorld")
    if not world then
        return nil
    end
    local jobMap = {
        CheckoutCounter = "SCAN",
        Register = "SCAN",
        Fridge = "REFILL_FRIDGE",
        FridgeDoor = "REFILL_FRIDGE",
        PrepCounter = "COOK",
        CoffeeMachine = "COOK",
        StockShelf = "STOCK",
        CCTVMonitor = "REPAIR",
        OfficeDesk = "REPAIR",
        BreakTable = "WASH_DISHES",
        AlleyMessage = "CLEAN",
        HiddenRoomFloor = "CLEAN",
    }
    local best, bestDist = nil, INTERACTION_RANGE
    for name in jobMap do
        local obj = world:FindFirstChild(name, true)
        if obj then
            local d = (obj.Position - root.Position).Magnitude
            if d < bestDist then
                bestDist = d
                best = { object = obj, jobId = jobMap[name] }
            end
        end
    end
    return best
end

function InteractionController:_buildPrompt()
    if self._promptGui then
        return
    end
    local gui = Instance.new("ScreenGui")
    gui.Name = "InteractionPrompt"
    gui.ResetOnSpawn = false
    gui.Parent = self._player:WaitForChild("PlayerGui")
    local label = Instance.new("TextLabel")
    label.Name = "Prompt"
    label.Text = ""
    label.Font = Enum.Font.Gotham
    label.TextSize = 14
    label.TextColor3 = Config.UI_THEME.text
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromOffset(240, 28)
    label.AnchorPoint = Vector2.new(0.5, 1)
    label.Position = UDim2.fromScale(0.5, 0.85)
    label.Parent = gui
    self._promptGui = gui
    self._promptLabel = label
end

function InteractionController:_setPrompt(text)
    self:_buildPrompt()
    if self._promptLabel then
        self._promptLabel.Text = text
    end
end

function InteractionController:_trigger()
    local target = self:_findTarget()
    if not target then
        return
    end
    R.InteractionRequest:FireServer("start", target.jobId, target.object.Name)
    self._activeJob = target.jobId
    -- simulate local job completion after the configured duration for feel
    local def = require(ReplicatedStorage.Modules.InteractionSystem).get(target.jobId)
    local duration = def and def.duration or 1
    task.delay(duration, function()
        if self._activeJob == target.jobId then
            R.InteractionRequest:FireServer("complete", target.jobId, target.object.Name)
            self._activeJob = nil
        end
    end)
end

function InteractionController:_update()
    local target = self:_findTarget()
    if target then
        self:_setPrompt("[E] " .. target.jobId)
        if UserInputService:IsActionPressed(INTERACT_KEY) then
            self:_trigger()
        end
    else
        self:_setPrompt("")
    end
end

function InteractionController:start()
    Players.CharacterAdded:Connect(function() end)
    RunService.RenderStepped:Connect(function()
        self:_update()
    end)
end

local controller = InteractionController.new()
controller:start()

return controller
