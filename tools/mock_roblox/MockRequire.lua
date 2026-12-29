--!strict
--[[
    MockRequire.lua
    Path-based require for project modules, designed to run under the standalone
    Luau compiler with MockRoblox preloaded. Roblox's `require` resolves relative
    to a ModuleScript; here we resolve relative to the project source root so
    modules can `require(Config)` style paths work via requireByPath.

    Usage (after MockRoblox is loaded):
        local MockRequire = require(script... ) -- but we load by path:
        -- In the runner we do: dofile("MockRoblox.lua") then set _G.__projectRoot
        -- then load this file and call MockRequire.setRoot(...)
--]]

local MockRequire = {}

local _root = nil
local _cache = {}

function MockRequire.setRoot(path: string)
    _root = path
end

function MockRequire.clearCache()
    _cache = {}
end

-- Strip leading "./" or "../" and resolve relative to root.
local function resolve(path: string): string
    path = path:gsub("^%./", "")
    -- normalize ../
    local segments = {}
    for seg in path:gmatch("[^/]+") do
        if seg == ".." then
            table.remove(segments)
        else
            table.insert(segments, seg)
        end
    end
    return table.concat(segments, "/")
end

function MockRequire.load(path: string)
    local rel = resolve(path)
    if _cache[rel] then
        return _cache[rel]
    end
    if not _root then
        error("MockRequire.setRoot must be called before load")
    end
    local full = _root .. "/" .. rel
    local f, err = loadfile(full)
    if not f then
        error("Cannot load module '" .. path .. "': " .. tostring(err), 2)
    end
    local result = f()
    _cache[rel] = result
    return result
end

-- Roblox-style require(script) is not supported here; use load("Config") etc.
function MockRequire.require(modulePath: string)
    return MockRequire.load(modulePath)
end

return MockRequire
