--!strict
--[[
    RemoteRegistry.lua (ModuleScript)
    Idempotently creates every remote declared in Remotes.lua inside
    ReplicatedStorage and returns a name -> remote table. Other server
    services require this module to access the remotes.

    Running this module more than once is safe: existing remotes are reused.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local remoteTable = {}

for name, decl in Remotes.DECLARATIONS do
    local existing = ReplicatedStorage:FindFirstChild(name)
    if existing then
        remoteTable[name] = existing
    else
        local remote
        if decl.request or decl.response then
            remote = Instance.new("RemoteFunction")
        else
            remote = Instance.new("RemoteEvent")
        end
        remote.Name = name
        remote.Parent = ReplicatedStorage
        remoteTable[name] = remote
    end
end

return remoteTable
