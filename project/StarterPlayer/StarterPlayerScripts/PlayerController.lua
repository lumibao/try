--!strict
--[[
    PlayerController.lua (LocalScript)
    Client-side player movement, third-person camera, and interaction prompt
    management. Reads input, drives the character, and detects nearby
    interactables to show prompts. All gameplay-affecting actions are
    requested from the server via remotes; the client never authorizes.

    Placement: StarterPlayer -> StarterPlayerScripts -> PlayerController
--]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Config.Config)
local RemoteRegistry = require(game.ServerScriptService.RemoteRegistry)
local R = RemoteRegistry

local PlayerController = {}
PlayerController.__index = PlayerController

local INTERACTION_RANGE = 6

function PlayerController.new()
    local self = setmetatable({
        _character = nil,
        _humanoid = nil,
        _prompts = {},
        _lastInputType = "MouseKeyboard",
    }, PlayerController)
    return self
end

function PlayerController:_setupCharacter(character)
    self._character = character
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    self._humanoid = humanoid
    if humanoid then
        humanoid.WalkSpeed = 16
        humanoid.JumpPower = 50
    end
    self:_buildCamera()
end

function PlayerController:_buildCamera()
    local camera = game.Workspace.CurrentCamera
    if not camera then
        return
    end
    -- third-person orbit offset
    camera.CameraType = Enum.CameraType.Custom
end

function PlayerController:_updateCamera()
    local camera = game.Workspace.CurrentCamera
    local character = self._character
    if not camera or not character then
        return
    end
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then
        return
    end
    -- offset behind and above the character
    local offset = Vector3.new(0, 5, 10)
    local target = root.CFrame * CFrame.new(offset)
    camera.CFrame = CFrame.new(target.Position, root.Position)
end

--- Detect the nearest interactable within range and fire the prompt callback.
function PlayerController:_findNearestInteractable()
    local character = self._character
    if not character then
        return nil
    end
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then
        return nil
    end
    local world = game.Workspace:FindFirstChild("OpenLateWorld")
    if not world then
        return nil
    end
    local nearest = nil
    local nearestDist = INTERACTION_RANGE
    -- check known interactable names
    local interactableNames = {
        "CheckoutCounter", "Register", "Fridge", "FridgeDoor",
        "PrepCounter", "CoffeeMachine", "StockShelf", "CCTVMonitor",
        "OfficeDesk", "BreakTable", "AlleyMessage", "HiddenRoomFloor",
    }
    for _, name in interactableNames do
        local obj = world:FindFirstChild(name, true)
        if obj then
            local dist = (obj.Position - root.Position).Magnitude
            if dist < nearestDist then
                nearestDist = dist
                nearest = obj
            end
        end
    end
    return nearest
end

function PlayerController:_handleInput()
    local character = self._character
    if not character then
        return
    end
    local humanoid = self._humanoid
    if not humanoid then
        return
    end
    -- movement is handled by Humanoid via Keyboard/Gamepad input automatically;
    -- we only manage the interaction action here.
    local actions = {
        ["Interaction"] = Enum.PlayerAction.Walk, -- placeholder; real action below
    }
    -- Interaction trigger (Space / E / tap)
    local interactionAction = Enum.PlayerAction.Jump -- reuse jump key as interaction trigger placeholder
    if UserInputService:IsActionPressed(interactionAction) then
        self:_triggerInteraction()
    end
end

function PlayerController:_triggerInteraction()
    local target = self:_findNearestInteractable()
    if not target then
        return
    end
    -- map interactable name to a job id and request the server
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
    local jobId = jobMap[target.Name]
    if jobId then
        R.InteractionRequest:FireServer("start", jobId, target.Name)
    end
end

function PlayerController:start()
    local player = Players.LocalPlayer
    Players.CharacterAdded:Connect(function(character)
        self:_setupCharacter(character)
    end)
    if player.Character then
        self:_setupCharacter(player.Character)
    end

    UserInputService.LastInputTypeChanged:Connect(function(inputType)
        self._lastInputType = tostring(inputType)
    end)

    RunService.RenderStepped:Connect(function()
        self:_updateCamera()
        self:_handleInput()
    end)
end

local controller = PlayerController.new()
controller:start()

return controller
