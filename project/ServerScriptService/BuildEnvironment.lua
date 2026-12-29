--!strict
--[[
    BuildEnvironment.lua (Script)
    Server entry point that runs the EnvironmentBuilder once at startup to
    construct the full 3D world. Idempotent: if the world folder already
    exists, it is removed and rebuilt so Studio edits don't conflict.
--]]

local EnvironmentBuilder = require(script.Parent.EnvironmentBuilder)

local function rebuild()
    local existing = game.Workspace:FindFirstChild("OpenLateWorld")
    if existing then
        existing:Clear()
        existing:Destroy()
    end
    local built = EnvironmentBuilder.build()
    print("[OpenLate] Environment built: " .. #built.interactables .. " interactables registered")
end

-- Build on server start. Wrapped in pcall so a build error doesn't crash
-- the whole server and is visible in the console.
local ok, err = pcall(rebuild)
if not ok then
    warn("[OpenLate] Environment build failed: " .. tostring(err))
end
