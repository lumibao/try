--!strict
--[[
    MockRoblox.lua
    A lightweight stub of the Roblox API surface, for running and unit-testing
    pure-logic modules outside of Studio. This is NOT a Roblox runtime; it only
    provides enough structure that modules referencing Color3, Enum, Instance,
    task, game, etc. can be loaded and their logic exercised.

    The stub objects are declared as GLOBAL variables (no `local`) so that
    `require("./MockRoblox")` installs them into the global environment for
    subsequently-required project modules.
--]]

-- ---------------------------------------------------------------- Color3
Color3 = {}
Color3.fromRGB = function(r, g, b)
    return { R = r / 255, G = g / 255, B = b / 255, _r = r, _g = g, _b = b }
end
Color3.new = function(r, g, b)
    return { R = r, G = g, B = b }
end

-- ---------------------------------------------------------------- UDim/UDim2
UDim = {}
UDim2 = {}
UDim.new = function(sX, sY) return { Scale = { X = sX, Y = sY } } end
UDim2.new = function(x, y) return { X = x, Y = y } end
UDim2.fromOffset = function(x, y) return UDim2.new(x, y) end

-- ---------------------------------------------------------------- Vector2/Vector3
Vector2 = {}
Vector3 = {}
Vector2.new = function(x, y) return { X = x, Y = y } end
Vector3.new = function(x, y, z) return { X = x, Y = y, Z = z } end
Vector3.zero = Vector3.new(0, 0, 0)

-- ---------------------------------------------------------------- Enum
Enum = {}
local function makeEnum(enumName, items)
    local e = {}
    for _, itemName in items do
        e[itemName] = { Name = itemName, EnumType = enumName, _value = itemName }
    end
    setmetatable(e, { __index = function(_, k)
        if k then return { Name = tostring(k), EnumType = enumName, _value = k } end
    end })
    return e
end
Enum.Font = makeEnum("Font", { "Gotham", "GothamBold", "GothamSemibold" })
Enum.KeyCode = makeEnum("KeyCode", { "A", "B", "Space", "Return" })
Enum.PlayerAction = makeEnum("PlayerAction", { "Jump", "Walk" })
Enum.Material = makeEnum("Material", { "Plastic", "Neon", "Metal", "Wood", "Concrete", "Glass" })
Enum.PartType = makeEnum("PartType", { "Box", "Cylinder", "Sphere" })
Enum.OrientationType = makeEnum("OrientationType", { "Axis", "Orthogonal" })
Enum.Stance = makeEnum("Stance", { "Normal", "Locked" })
Enum.RollType = makeEnum("RollType", { "None", "Chanfe", "Rocket" })
Enum.HitboxInsets = makeEnum("HitboxInsets", { "All" })
Enum.RunType = makeEnum("RunType", { "Walk", "Fly" })
Enum.ErrorBehavior = makeEnum("ErrorBehavior", { "Output", "Continue" })
Enum.TweenType = makeEnum("TweenType", { "Sine", "Quad", "Cubic", "Elastic", "Bounce", "Expo" })
Enum.EmissionStyle = makeEnum("EmissionStyle", { "None", "Stream", "Void" })
Enum.Shape = makeEnum("Shape", { "Block", "Cylinder", "Sphere", "Ball" })
Enum.ListStyle = makeEnum("ListStyle", { "Simple", "SquareButton" })
Enum.ButtonStyle = makeEnum("ButtonStyle", { "Automatic", "Custom" })
Enum.TextScaleType = makeEnum("TextScaleType", { "Absolute", "RelativeToWindow" })
Enum.ClippingBehavior = makeEnum("ClippingBehavior", { "Legacy", "ClipToParent" })

-- ---------------------------------------------------------------- Instance
Instance = {}
local _nodeMeta = {
    __index = function(self, k)
        if k == "Parent" then return self._parent end
        if k == "Children" then
            local ch = {}
            for _, c in self._children do table.insert(ch, c) end
            return ch
        end
        if k == "Name" then return self._name end
        return nil
    end,
    __newindex = function(self, k, v)
        if k == "Parent" then
            if v == nil then
                if self._parent then
                    local idx = table.find(self._parent._children, self)
                    if idx then table.remove(self._parent._children, idx) end
                end
                self._parent = nil
            else
                if self._parent then
                    local idx = table.find(self._parent._children, self)
                    if idx then table.remove(self._parent._children, idx) end
                end
                self._parent = v
                table.insert(v._children, self)
            end
        elseif k == "Name" then
            self._name = v
        else
            rawset(self, k, v)
        end
    end,
}

local function newInstance(className, name)
    local obj = {
        ClassName = className,
        _name = name or className,
        _parent = nil,
        _children = {},
        _properties = {},
    }
    setmetatable(obj, _nodeMeta)
    return obj
end

Instance.new = function(className, ...)
    local obj = newInstance(className)
    for i = 1, select("#", ...) do
        local arg = select(i, ...)
        if i == 1 and type(arg) == "table" then
            for k, v in arg do
                obj[k] = v
            end
        else
            obj._properties["arg" .. i] = arg
        end
    end
    return obj
end

Instance.IsA = function(self, className)
    return self.ClassName == className
end

-- ---------------------------------------------------------------- task
task = {}
task.wait = function(...)
    local total = 0
    for i = 1, select("#", ...) do
        total += select(i, ...)
    end
    return total
end
task.defer = function(fn, ...)
    return fn(...)
end
task.spawn = function(fn, ...)
    task.defer(fn, ...)
    return 1
end
task.delay = function(_, fn, ...)
    fn(...)
    return 1
end
task.stop = function() end
task.cancel = function() end

-- ---------------------------------------------------------------- game / workspace
game = {}
game.Players = {
    GetPlayerFromCharacter = function() return nil end,
    GetPlayerFromUserId = function() return nil end,
}
game.ServerStorage = newInstance("Folder", "ServerStorage")
game.ServerScriptService = newInstance("Folder", "ServerScriptService")
game.ReplicatedStorage = newInstance("Folder", "ReplicatedStorage")
game.Lighting = newInstance("Folder", "Lighting")
game.SoundService = newInstance("Folder", "SoundService")

workspace = newInstance("Workspace", "Workspace")
workspace.CurrentCamera = newInstance("Camera", "Camera")

-- ---------------------------------------------------------------- spawn
spawn = function(fn, ...)
    fn(...)
    return 1
end

-- ---------------------------------------------------------------- TweenService stub
TweenService = {}
TweenService.Create = function(instance, props)
    local tw = { _tween = props, _instance = instance }
    function tw:Play() end
    function tw:Cancel() end
    function tw:Complete() end
    function tw:Stop() end
    return tw
end

-- ---------------------------------------------------------------- RemoteEvent/RemoteFunction stubs
RemoteEvent = {}
RemoteFunction = {}
RemoteEvent.new = function(name)
    local r = newInstance("RemoteEvent", name)
    function r:FireClient() end
    function r:FireAllClients() end
    function r:FireServer() end
    function r:OnClientEvent(cb) end
    function r:OnServerEvent(cb) end
    return r
end
RemoteFunction.new = function(name)
    local r = newInstance("RemoteFunction", name)
    function r:InvokeClient() end
    function r:InvokeServer() end
    function r:OnClientInvoke(cb) end
    function r:OnServerInvoke(cb) end
    return r
end

-- ---------------------------------------------------------------- CollectionService
CollectionService = {}
CollectionService.GetCollection = function(name)
    return {
        _items = {},
        AddItem = function(self, i) table.insert(self._items, i) end,
        RemoveItem = function(self, i)
            local idx = table.find(self._items, i)
            if idx then table.remove(self._items, idx) end
        end,
        GetItems = function(self) return self._items end,
    }
end
CollectionService.HasTag = function() return false end
CollectionService.AddTag = function() end
CollectionService.GetTagged = function() return {} end

-- ---------------------------------------------------------------- UserInputService
UserInputService = {}
UserInputService.LastInputType = "MouseKeyboard"

-- ---------------------------------------------------------------- DataStoreService stub
DataStoreService = {}
DataStoreService.GetDataStore = function(name)
    return {
        GetAsync = function(self, key) return nil, "mock" end,
        SetAsync = function(self, key, val) return true end,
        UpdateAsync = function(self, key, fn) return fn({}) end,
    }
end

-- ---------------------------------------------------------------- MarketplaceService stub
MarketplaceService = {}
MarketplaceService.PromptProductPurchase = function() return "Success", 100 end
MarketplaceService.PromptGamePassPurchase = function() return "Success" end
MarketplaceService.GetProductInfo = function() return { PriceInRobux = 100 } end
MarketplaceService.GetGamePassInfo = function() return { PriceInRobux = 100 } end

-- ---------------------------------------------------------------- Sound stub
Sound = {}
Sound.__index = function(self) return function() end end
setmetatable(Sound, Sound)

-- ---------------------------------------------------------------- capture prints
local _printBuffer = {}
local _realPrint = print
print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do
        table.insert(parts, tostring(select(i, ...)))
    end
    local line = table.concat(parts, " ")
    table.insert(_printBuffer, line)
    _realPrint(line)
end
__mockPrintBuffer = _printBuffer

-- a stub `script` for LocalScripts/Scripts loaded as main chunks
script = { Parent = newInstance("ModuleScript", "scriptParent"), Name = "script" }

return {
    Color3 = Color3, UDim = UDim, UDim2 = UDim2, Vector2 = Vector2, Vector3 = Vector3,
    Enum = Enum, Instance = Instance, task = task, game = game, workspace = workspace,
    spawn = spawn, TweenService = TweenService, RemoteEvent = RemoteEvent,
    RemoteFunction = RemoteFunction, CollectionService = CollectionService,
    UserInputService = UserInputService, DataStoreService = DataStoreService,
    MarketplaceService = MarketplaceService, Sound = Sound,
    print = print, script = script, __mockPrintBuffer = __mockPrintBuffer,
}
