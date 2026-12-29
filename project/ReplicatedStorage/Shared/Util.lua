--!strict
--[[
    Util.lua
    Shared pure-logic utilities. No Roblox service dependencies, so these are
    unit-testable in the standalone Luau harness.
--]]

local Util = {}

local _idCounter = 0

--- Monotonic, process-local unique id generator.
--- Combined with a prefix, produces stable-ish identifiers for customers,
--- events, and jobs. Not a security identifier.
function Util.newId(prefix: string): string
    _idCounter += 1
    return string.format("%s-%d", prefix, _idCounter)
end

--- Clamp a number to [min, max].
function Util.clamp(value: number, min: number, max: number): number
    if value < min then
        return min
    end
    if value > max then
        return max
    end
    return value
end

--- Linear interpolation.
function Util.lerp(a: number, b: number, t: number): number
    return a + (b - a) * t
end

--- Inverse-lerp; returns t where a + (b-a)*t == value.
function Util.invLerp(a: number, b: number, value: number): number
    if b == a then
        return 0
    end
    return (value - a) / (b - a)
end

--- Map a value from one range to another.
function Util.map(value: number, inMin: number, inMax: number, outMin: number, outMax: number): number
    return Util.lerp(outMin, outMax, Util.clamp(Util.invLerp(inMin, inMax, value), 0, 1))
end

--- Round to `digits` decimal places.
function Util.round(value: number, digits: number): number
    local factor = 10 ^ digits
    return math.floor(value * factor + 0.5) / factor
end

--- Easing functions for animation/UI tween feel.
local function easeInOutQuad(t: number): number
    if t < 0.5 then
        return 2 * t * t
    end
    return 1 - math.pow(-2 * t + 2, 2) / 2
end

local function easeOutCubic(t: number): number
    return 1 - math.pow(1 - t, 3)
end

function Util.easeInOutQuad(t: number): number
    return easeInOutQuad(Util.clamp(t, 0, 1))
end

function Util.easeOutCubic(t: number): number
    return easeOutCubic(Util.clamp(t, 0, 1))
end

--- Weighted random selection from a list of {value, weight} pairs.
--- Returns the chosen element, or nil if the list is empty / all weights zero.
function Util.weightedChoice(pairs: { { value: any, weight: number } }): any?
    if #pairs == 0 then
        return nil
    end
    local total = 0
    for _, pair in pairs do
        total += pair.weight
    end
    if total <= 0 then
        return pairs[1].value
    end
    local roll = math.random() * total
    local acc = 0
    for _, pair in pairs do
        acc += pair.weight
        if roll <= acc then
            return pair.value
        end
    end
    return pairs[#pairs].value
end

--- Pick a random element from an array.
function Util.randomChoice(list: { any }): any?
    local n = #list
    if n == 0 then
        return nil
    end
    return list[math.random(1, n)]
end

--- Shuffle an array in place and return it.
function Util.shuffle(list: { any }): { any }
    for i = #list, 2, -1 do
        local j = math.random(1, i)
        local tmp = list[i]
        list[i] = list[j]
        list[j] = tmp
    end
    return list
end

--- Format a number of Robux with thousands separators.
function Util.formatRobux(amount: number): string
    local rounded = math.floor(amount)
    local sign = ""
    if rounded < 0 then
        sign = "-"
        rounded = -rounded
    end
    local s = tostring(rounded)
    local out = {}
    local len = #s
    for i = 1, len do
        -- insert a comma before position i when the digits from i to the end
        -- form a complete group of three (and i is not the first digit)
        if i > 1 and (len - i + 1) % 3 == 0 then
            table.insert(out, ",")
        end
        table.insert(out, s:sub(i, i))
    end
    return sign .. table.concat(out)
end

--- Format seconds as M:SS.
function Util.formatTime(seconds: number): string
    seconds = math.max(0, math.floor(seconds))
    local m = math.floor(seconds / 60)
    local s = seconds % 60
    return string.format("%d:%02d", m, s)
end

--- Deep-ish table clone for plain data tables.
function Util.cloneTable(tbl: any): any
    if type(tbl) ~= "table" then
        return tbl
    end
    local out = {}
    for k, v in tbl do
        out[k] = Util.cloneTable(v)
    end
    return out
end

--- Safe table access with a default.
function Util.get(tbl: any, key: any, defaultValue: any): any
    if type(tbl) == "table" and tbl[key] ~= nil then
        return tbl[key]
    end
    return defaultValue
end

return Util
