--!strict
--[[
    Remotes.lua
    Declaration of all server<->client remotes. Created once on the server by
    InitRemotes and referenced by both sides.

    All gameplay-affecting remotes are invoked from the CLIENT but handled on
    the SERVER, which validates every request. The client never authorizes
    anything itself.
--]]

local Remotes = {}

-- Each entry: name -> { request, response, oneWay }
-- request/response: supports OnServerInvoke/OnClientInvoke
-- oneWay: server->client only (OnServerEvent only)
Remotes.DECLARATIONS = {
    -- Shift state broadcast (server -> all clients)
    ShiftStateChanged = { request = false, response = false, oneWay = true },
    -- A client requests to start/join the shift flow
    RequestStartShift = { request = true, response = false, oneWay = false },
    -- Client reports interaction progress (server validates & authorizes job)
    InteractionRequest = { request = true, response = true, oneWay = false },
    -- HUD asks server for current shift snapshot (client -> server -> client)
    RequestShiftSnapshot = { request = true, response = true, oneWay = false },
    -- Customer service notifies clients to spawn a local customer visual
    SpawnCustomer = { request = false, response = false, oneWay = true },
    RemoveCustomer = { request = false, response = false, oneWay = true },
    -- Customer interaction (click to serve)
    RequestServeCustomer = { request = true, response = true, oneWay = false },
    -- Event service -> clients: trigger a visual/audio event
    TriggerEvent = { request = false, response = false, oneWay = true },
    -- Economy: client requests a transaction (server authoritative)
    EconomyRequest = { request = true, response = true, oneWay = false },
    -- GamePass: client requests to purchase (server uses MarketplaceService)
    PurchasePass = { request = true, response = true, oneWay = false },
    -- Player data: client requests profile snapshot
    RequestProfile = { request = true, response = true, oneWay = false },
    -- Player reports progress/completion (server validates against jobs)
    ProgressReport = { request = true, response = true, oneWay = false },
    -- Admin commands from a privileged client
    AdminCommand = { request = true, response = true, oneWay = false },
    -- Staff management (owner-only, server-validated)
    StaffManage = { request = true, response = true, oneWay = false },
    -- Announcement broadcast
    Announcement = { request = false, response = false, oneWay = true },
    -- Player teleport request (admin bring)
    TeleportRequest = { request = true, response = false, oneWay = false },
    -- NPC local-state sync for carried/anim state
    NPCStateSync = { request = false, response = false, oneWay = true },
    -- CCTV anomaly broadcast
    CCTVAnomaly = { request = false, response = false, oneWay = true },
}

-- Returns the declaration for a remote name, or nil if invalid.
function Remotes.get(name: string)
    return Remotes.DECLARATIONS[name]
end

-- List of all remote name strings.
function Remotes.names()
    local out = {}
    for name in Remotes.DECLARATIONS do
        table.insert(out, name)
    end
    return out
end

return Remotes
