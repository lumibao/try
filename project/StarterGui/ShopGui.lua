--!strict
--[[
    ShopGui.lua (LocalScript)
    Client-side Game Pass shop. Requests the pass list from the server,
    displays it, and sends purchase requests via the PurchasePass remote.
    The server verifies ownership; the client never grants benefits directly.

    Placement: StarterGui -> ShopGui
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config.Config)
local GuiBuilder = require(ReplicatedStorage.Modules.GuiBuilder)
local RemoteRegistry = require(game.ServerScriptService.RemoteRegistry)
local R = RemoteRegistry

local ShopGui = {}
ShopGui.__index = ShopGui

function ShopGui.new()
    local self = setmetatable({
        _player = Players.LocalPlayer,
        _gui = nil,
    }, ShopGui)
    return self
end

function ShopGui:_build()
    if self._gui then
        return
    end
    local passes = {}
    -- build from config (server is authoritative for ownership; the list is
    -- static config so the client can render the catalog).
    for key, pass in Config.GAME_PASSES do
        table.insert(passes, {
            key = key,
            title = pass.title,
            priceRobux = pass.priceRobux,
            configured = pass.id > 0,
            benefits = pass.benefits,
        })
    end
    self._gui = GuiBuilder.buildGamePassShop(self._player, passes)
    self:_wireButtons()
end

function ShopGui:_wireButtons()
    local screen = self._gui:FindFirstChild("ShopScreen")
    if not screen then
        return
    end
    local idx = 1
    while screen:FindFirstChild("PassCard" .. tostring(idx)) do
        local card = screen:FindFirstChild("PassCard" .. tostring(idx))
        local buyBtn = card:FindFirstChild("BuyButton")
        if buyBtn then
            local key = Config.GAME_PASSES and (function()
                local keys = {}
                for k in Config.GAME_PASSES do table.insert(keys, k) end
                return keys[idx]
            end)()
            local handler = function()
                if not key then
                    return
                end
                local result = R.PurchasePass:InvokeServer(key)
                if result and result.ok then
                    print("[Shop] Purchased " .. key)
                else
                    print("[Shop] Purchase failed: " .. (result and result.reason or "unknown"))
                end
            end
            buyBtn.MouseButton1Click:Connect(handler)
            buyBtn.TouchTap:Connect(handler)
        end
        idx += 1
    end
end

function ShopGui:show()
    self:_build()
end

return ShopGui
