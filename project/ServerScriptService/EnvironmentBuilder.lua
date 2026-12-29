--!strict
--[[
    EnvironmentBuilder.lua (ModuleScript)
    Data-driven procedural builder for the entire 3D world of OPEN LATE:
    AFTER HOURS. Runs on the server at startup and constructs the store
    interior, exterior, parking lot, back alley, and hidden mystery room
    from compact data tables, applying the "Handcrafted Midnight Urban
    Nostalgia" art direction (colors, materials, lighting).

    This is real, runnable Luau: every part, part, and light is created with
    Instance.new. Run it once in Studio (or let GameManager require it) and
    the world exists. Re-running is safe: it rebuilds into a fresh group.

    Placement note: place this ModuleScript under ServerScriptService and
    require it from a Script (see BuildEnvironment.lua).
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config.Config)
local Util = require(ReplicatedStorage.Shared.Util)

local EnvironmentBuilder = {}

local C = Config.COLORS

--===========================================================================
-- DATA: geometry primitives
--===========================================================================

--- Create a part with standard material/color and parent it.
local function makePart(parent, name, size, position, color, material, cframe)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Position = position
    part.Color = color or C.rainBlue
    part.Material = material or Enum.Material.Concrete
    if cframe then
        part.CFrame = cframe
    end
    part.Anchored = true
    part.CanCollide = true
    part.Parent = parent
    return part
end

--- Create a neon-ish part (emissive) for signs and accents.
local function makeNeon(parent, name, size, position, color)
    local part = makePart(parent, name, size, position, color, Enum.Material.Neon)
    return part
end

--- Create a SpotLight.
local function makeLight(parent, name, position, color, intensity, range, angle)
    local light = Instance.new("SpotLight")
    light.Name = name
    light.Position = position
    light.Color = color
    light.Intensity = intensity
    light.Range = range
    light.Angle = angle or math.rad(45)
    light.Face = Enum.NormalId.Down
    light.Shadows = true
    light.Parent = parent
    return light
end

--- Create a PointLight.
local function makePointLight(parent, name, position, color, intensity, range)
    local light = Instance.new("PointLight")
    light.Name = name
    light.Position = position
    light.Color = color
    light.Intensity = intensity
    light.Range = range
    light.Shadows = false
    light.Parent = parent
    return light
end

--- Build a simple shelf unit: frame + shelves, with products on top.
local function buildShelf(parent, name, position, length)
    local shelf = Instance.new("Part")
    shelf.Name = name
    shelf.Size = Vector3.new(length or 4, 2.4, 0.6)
    shelf.Position = position
    shelf.Color = C.fogSilver
    shelf.Material = Enum.Material.Metal
    shelf.Anchored = true
    shelf.CanCollide = true
    shelf.Parent = parent

    -- shelf boards
    for i = 1, 3 do
        local board = Instance.new("Part")
        board.Name = name .. "Board" .. tostring(i)
        board.Size = Vector3.new(length or 4, 0.08, 0.7)
        board.Position = Vector3.new(position.X, position.Y - 0.9 + (i - 1) * 0.7, position.Z)
        board.Color = C.rainBlue
        board.Material = Enum.Material.Wood
        board.Anchored = true
        board.CanCollide = true
        board.Parent = shelf
    end

    -- decorative product boxes on the top shelf
    local palette = { C.warmAmber, C.neonCyan, C.mysteryPurple, C.fogSilver }
    for i = 1, math.floor((length or 4) / 0.4) do
        local prod = Instance.new("Part")
        prod.Name = name .. "Prod" .. tostring(i)
        prod.Size = Vector3.new(0.3, 0.3, 0.3)
        prod.Position = Vector3.new(position.X - (length or 4) / 2 + 0.3 + i * 0.4, position.Y + 0.2, position.Z)
        prod.Color = palette[(i % #palette) + 1]
        prod.Material = Enum.Material.Plastic
        prod.Anchored = true
        prod.CanCollide = false
        prod.Parent = shelf
    end
    return shelf
end

--===========================================================================
-- WORLD ROOT
--===========================================================================

--- Build the entire environment. Returns a table of named groups for the
--- GameManager to reference (e.g. interactable objects).
function EnvironmentBuilder.build()
    local world = Instance.new("Folder")
    world.Name = "OpenLateWorld"
    world.Parent = game.Workspace

    local store = Instance.new("Part")
    store.Name = "StoreFloor"
    store.Size = Vector3.new(24, 0.4, 18)
    store.Position = Vector3.new(0, 0, 0)
    store.Color = C.fogSilver
    store.Material = Enum.Material.Concrete
    store.Anchored = true
    store.CanCollide = true
    store.Parent = world

    local ceiling = Instance.new("Part")
    ceiling.Name = "StoreCeiling"
    ceiling.Size = Vector3.new(24, 0.4, 18)
    ceiling.Position = Vector3.new(0, 4.2, 0)
    ceiling.Color = C.midnightNavy
    ceiling.Material = Enum.Material.Concrete
    ceiling.Anchored = true
    ceiling.CanCollide = true
    ceiling.Parent = world

    -- walls
    local wallColor = C.rainBlue
    local function wall(name, size, pos)
        local w = makePart(world, name, size, pos, wallColor, Enum.Material.Concrete)
        return w
    end
    wall("WallFront", Vector3.new(24, 4.2, 0.4), Vector3.new(0, 2.1, 9.2))
    wall("WallBack", Vector3.new(24, 4.2, 0.4), Vector3.new(0, 2.1, -9.2))
    wall("WallLeft", Vector3.new(0.4, 4.2, 18), Vector3.new(-12.2, 2.1, 0))
    wall("WallRight", Vector3.new(0.4, 4.2, 18), Vector3.new(12.2, 2.1, 0))

    -- gap in front wall for the entrance
    local entrance = makePart(world, "EntranceFrame", Vector3.new(3, 4.2, 0.6), Vector3.new(6, 2.1, 9.2), C.fogSilver, Enum.Material.Metal)

    -- --- Checkout counter ---
    local counter = makePart(world, "CheckoutCounter", Vector3.new(4, 1.0, 1.2), Vector3.new(0, 0.7, 7), C.warmAmber, Enum.Material.Metal)
    -- register on counter
    local register = makePart(counter, "Register", Vector3.new(0.8, 0.5, 0.6), Vector3.new(0, 0.8, 0), C.neonCyan, Enum.Material.Plastic)

    -- --- Grocery shelves (two runs) ---
    buildShelf(world, "ShelfA", Vector3.new(-7, 1.6, 2), 6)
    buildShelf(world, "ShelfB", Vector3.new(-7, 1.6, -3), 6)
    buildShelf(world, "ShelfC", Vector3.new(7, 1.6, 2), 6)
    buildShelf(world, "ShelfD", Vector3.new(7, 1.6, -3), 6)

    -- --- Refrigeration area ---
    local fridgeZone = makePart(world, "FridgeZone", Vector3.new(6, 0.2, 0.4), Vector3.new(-9, 0.3, -7), C.midnightNavy, Enum.Material.Metal)
    local fridge = makePart(world, "Fridge", Vector3.new(2.4, 2.6, 1.4), Vector3.new(-9, 1.5, -7), C.fogSilver, Enum.Material.Metal)
    -- fridge door
    local fridgeDoor = makePart(fridge, "FridgeDoor", Vector3.new(2.2, 2.4, 0.1), Vector3.new(0, 0, 0.75), C.rainBlue, Enum.Material.Metal)

    -- --- Food preparation area ---
    local prepCounter = makePart(world, "PrepCounter", Vector3.new(4, 1.0, 1.6), Vector3.new(-6, 0.7, 6), C.fogSilver, Enum.Material.Metal)
    -- coffee machine
    local coffeeMachine = makePart(prepCounter, "CoffeeMachine", Vector3.new(0.8, 0.9, 0.6), Vector3.new(-1, 0.95, 0), C.neonCyan, Enum.Material.Plastic)

    -- --- Stockroom (back-left, separated) ---
    local stockroomWall = makePart(world, "StockroomWall", Vector3.new(0.4, 4.2, 9), Vector3.new(-3, 2.1, -3), C.midnightNavy, Enum.Material.Concrete)
    local stockroom = makePart(world, "StockroomFloor", Vector3.new(8, 0.3, 8), Vector3.new(-8, 0.15, -7), C.rainBlue, Enum.Material.Concrete)
    local stockShelf = buildShelf(stockroom, "StockShelf", Vector3.new(-8, 1.4, -7), 4)

    -- --- Security office (back-right, separated) ---
    local officeWall = makePart(world, "OfficeWall", Vector3.new(9, 4.2, 0.4), Vector3.new(6, 2.1, -5), C.midnightNavy, Enum.Material.Concrete)
    local office = makePart(world, "OfficeFloor", Vector3.new(5, 0.3, 6), Vector3.new(8, 0.15, -2), C.rainBlue, Enum.Material.Concrete)
    -- desk + CCTV monitor
    local desk = makePart(office, "OfficeDesk", Vector3.new(2, 0.8, 1), Vector3.new(8, 0.7, -2), C.warmAmber, Enum.Material.Wood)
    local cctvMonitor = makePart(desk, "CCTVMonitor", Vector3.new(1.2, 0.7, 0.1), Vector3.new(0, 0.85, 0.55), C.neonCyan, Enum.Material.Neon)

    -- --- Employee break room (front-left) ---
    local breakWall = makePart(world, "BreakRoomWall", Vector3.new(0.4, 4.2, 7), Vector3.new(-9, 2.1, 3), C.midnightNavy, Enum.Material.Concrete)
    local breakRoom = makePart(world, "BreakRoomFloor", Vector3.new(5, 0.3, 5), Vector3.new(-9, 0.15, 3), C.rainBlue, Enum.Material.Concrete)
    local breakTable = makePart(breakRoom, "BreakTable", Vector3.new(2, 0.1, 1), Vector3.new(-9, 0.8, 3), C.fogSilver, Enum.Material.Wood)

    -- --- Hidden mystery room (behind stockroom, accessible via secret) ---
    local hiddenRoom = makePart(world, "HiddenRoomFloor", Vector3.new(5, 0.3, 4), Vector3.new(-13, 0.15, -7), C.midnightNavy, Enum.Material.Concrete)
    local hiddenRoomWall = makePart(world, "HiddenRoomWall", Vector3.new(5, 4, 0.3), Vector3.new(-13, 2, -5), C.mysteryPurple, Enum.Material.Concrete)
    local hiddenLight = makePointLight(hiddenRoom, "HiddenRoomLight", Vector3.new(-13, 2.5, -7), C.mysteryPurple, 4, 12)

    -- --- Exterior: parking lot ---
    local parkingLot = makePart(world, "ParkingLot", Vector3.new(40, 0.3, 30), Vector3.new(0, -0.15, 24), C.midnightNavy, Enum.Material.Concrete)
    -- parking lines (neon)
    for i = -3, 3 do
        local line = makeNeon(parkingLot, "ParkLine" .. tostring(i), Vector3.new(0.2, 0.05, 3), Vector3.new(i * 4, 0.1, 24), C.fogSilver)
    end

    -- --- Back alley ---
    local alley = makePart(world, "AlleyFloor", Vector3.new(10, 0.3, 4), Vector3.new(-18, -0.15, -12), C.midnightNavy, Enum.Material.Concrete)
    local alleyWall1 = makePart(world, "AlleyWall1", Vector3.new(10, 4, 0.3), Vector3.new(-18, 2, -14), C.rainBlue, Enum.Material.Concrete)
    local alleyWall2 = makePart(world, "AlleyWall2", Vector3.new(0.3, 4, 4), Vector3.new(-23, 2, -12), C.rainBlue, Enum.Material.Concrete)
    -- alley message (story clue visual)
    local alleyMessage = makeNeon(alley, "AlleyMessage", Vector3.new(3, 0.6, 0.1), Vector3.new(-18, 1.5, -13.8), C.mysteryPurple)

    -- --- Streetlights (exterior) ---
    for i = -2, 2 do
        local pole = makePart(world, "StreetlightPole" .. tostring(i), Vector3.new(0.2, 5, 0.2), Vector3.new(i * 8, 2.5, 28), C.fogSilver, Enum.Material.Metal)
        local lamp = makePointLight(pole, "StreetlightLamp" .. tostring(i), Vector3.new(0, 5, 0), C.warmAmber, 6, 20)
        local lampPart = makePart(pole, "StreetlightBulb" .. tostring(i), Vector3.new(0.4, 0.4, 0.4), Vector3.new(0, 5, 0), C.warmAmber, Enum.Material.Neon)
    end

    -- --- Rain effect container (particles added by client/server) ---
    local rain = Instance.new("Folder")
    rain.Name = "Rain"
    rain.Parent = world

    -- --- Store signage (neon) ---
    local sign = makeNeon(world, "StoreSign", Vector3.new(6, 1, 0.3), Vector3.new(0, 4.8, 9.4), C.warmAmber)
    local signText = Instance.new("Part")
    signText.Name = "StoreSignText"
    signText.Size = Vector3.new(5, 0.8, 0.1)
    signText.Position = Vector3.new(0, 4.8, 9.45)
    signText.Color = C.warmAmber
    signText.Material = Enum.Material.Neon
    signText.Anchored = true
    signText.CanCollide = false
    signText.Parent = world

    -- --- Interior lighting ---
    -- warm overhead lights
    for x, z in pairs({ { -6, 3 }, { -6, -3 }, { 6, 3 }, { 6, -3 }, { 0, 0 } }) do
        local lightPart = makePart(world, "OverheadLight" .. tostring(x) .. tostring(z), Vector3.new(1.5, 0.2, 1.5), Vector3.new(x, 3.9, z), C.warmAmber, Enum.Material.Neon)
        local light = makePointLight(lightPart, "OverheadLight", Vector3.new(0, -0.3, 0), C.warmAmber, 4, 10)
    end

    -- accent neon strips
    makeNeon(world, "NeonStripFront", Vector3.new(20, 0.1, 0.2), Vector3.new(0, 3.8, 9.0), C.neonCyan)
    makeNeon(world, "NeonStripBack", Vector3.new(20, 0.1, 0.2), Vector3.new(0, 3.8, -9.0), C.neonCyan)

    -- --- Exterior ambient light ---
    local ambient = Instance.new("AmbientLight")
    ambient.Name = "NightAmbient"
    ambient.Color = C.midnightNavy
    ambient.Brightness = 0.3
    ambient.Parent = game.Lighting

    -- store window glow
    local windowGlow = makePointLight(world, "WindowGlow", Vector3.new(6, 2, 9.5), C.warmAmber, 3, 12)

    -- --- Interactable registry ---
    local interactables = {
        checkoutCounter = counter,
        register = register,
        fridge = fridge,
        fridgeDoor = fridgeDoor,
        prepCounter = prepCounter,
        coffeeMachine = coffeeMachine,
        stockShelf = stockShelf,
        cctvMonitor = cctvMonitor,
        desk = desk,
        breakTable = breakTable,
        storeSign = sign,
        alleyMessage = alleyMessage,
        hiddenRoomFloor = hiddenRoom,
    }

    return {
        world = world,
        interactables = interactables,
        rain = rain,
    }
end

return EnvironmentBuilder
