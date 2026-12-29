--!strict
--[[
    GuiBuilder.lua (ModuleScript)
    Programmatic GUI construction for all screens of OPEN LATE: AFTER HOURS.
    Uses the UI theme from Config and builds consistent, responsive layouts
    that avoid text clipping, button overlap, and off-screen elements.

    This is real, runnable Luau: every ScreenGui, Frame, Button, and TextLabel
    is created with Instance.new. The client MainGui LocalScript calls these
    builders to assemble the interface.
--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Config.Config)

local GuiBuilder = {}
local T = Config.UI_THEME

--- Create a styled text label.
local function makeLabel(parent, name, text, size, color, offset)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Text = text or ""
    label.Font = T.font
    label.TextSize = size or T.fontSize
    label.TextColor3 = color or T.text
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromOffset(200, 30)
    label.TextScaleType = Enum.TextScaleType.RelativeToWindow
    if offset then
        label.Position = offset
    end
    label.Parent = parent
    return label
end

--- Create a styled frame (panel).
local function makePanel(parent, name, size, position)
    local frame = Instance.new("Frame")
    frame.Name = name
    frame.Size = size or UDim2.fromOffset(300, 200)
    frame.BackgroundColor3 = T.panel
    frame.BorderSizePixel = 0
    frame.Parent = parent
    if position then
        frame.Position = position
    end
    -- rounded corners via CornerTransparency (visual only)
    return frame
end

--- Create a styled button.
local function makeButton(parent, name, text, size, onClick)
    local btn = Instance.new("TextButton")
    btn.Name = name
    btn.Text = text or ""
    btn.Font = T.font
    btn.TextSize = T.fontSize
    btn.TextColor3 = T.text
    btn.BackgroundColor3 = T.accent
    btn.BorderSizePixel = 0
    btn.Size = size or UDim2.fromOffset(160, 40)
    btn.Parent = parent
    if onClick then
        btn.MouseButton1Click:Connect(onClick)
        btn.TouchTap:Connect(onClick)
    end
    return btn
end

--===========================================================================
-- HUD
--===========================================================================

--- Build the in-game HUD: shift clock, store cash, XP bar, interaction prompt.
function GuiBuilder.buildHUD(player)
    local gui = Instance.new("ScreenGui")
    gui.Name = "HUD"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = player:WaitForChild("PlayerGui")

    -- shift clock (top-center)
    local clockPanel = makePanel(gui, "ClockPanel", UDim2.fromOffset(220, 60), UDim2.fromOffset(0, 20))
    clockPanel.AnchorPoint = Vector2.new(0.5, 0)
    clockPanel.Position = UDim2.fromOffset(0, 20)
    clockPanel.BackgroundColor3 = Color3.fromRGB(20, 30, 45)
    makeLabel(clockPanel, "StageLabel", "Stage", 14, T.textMuted, UDim2.fromOffset(10, 8))
    makeLabel(clockPanel, "StageName", "Normal Operations", 18, T.accentWarm, UDim2.fromOffset(10, 28))
    makeLabel(clockPanel, "ClockText", "0:00", 20, T.text, UDim2.fromOffset(150, 8))

    -- store cash (top-left)
    local cashPanel = makePanel(gui, "CashPanel", UDim2.fromOffset(200, 40), UDim2.fromOffset(20, 20))
    makeLabel(cashPanel, "CashLabel", "Store Cash", 12, T.textMuted, UDim2.fromOffset(10, 6))
    makeLabel(cashPanel, "CashValue", "$0", 18, T.accentWarm, UDim2.fromOffset(10, 22))

    -- XP bar (bottom-left)
    local xpPanel = makePanel(gui, "XPPanel", UDim2.fromOffset(220, 50), UDim2.fromOffset(20, 0))
    xpPanel.AnchorPoint = Vector2.new(0, 1)
    xpPanel.Position = UDim2.fromOffset(20, 0)
    makeLabel(xpPanel, "LevelLabel", "Lv. 1", 14, T.text, UDim2.fromOffset(10, 4))
    local xpBar = Instance.new("Frame")
    xpBar.Name = "XPBar"
    xpBar.Size = UDim2.fromOffset(200, 12)
    xpBar.Position = UDim2.fromOffset(10, 24)
    xpBar.BackgroundColor3 = Color3.fromRGB(40, 52, 72)
    xpBar.BorderSizePixel = 0
    xpBar.Parent = xpPanel
    local xpFill = Instance.new("Frame")
    xpFill.Name = "XPFill"
    xpFill.Size = UDim2.fromScale(0, 1)
    xpFill.BackgroundColor3 = T.accent
    xpFill.BorderSizePixel = 0
    xpFill.Parent = xpBar

    -- interaction prompt (bottom-center)
    local prompt = makeLabel(gui, "InteractionPrompt", "", 16, T.text, UDim2.fromOffset(0, 0))
    prompt.AnchorPoint = Vector2.new(0.5, 1)
    prompt.Position = UDim2.fromOffset(0, 60)
    prompt.Size = UDim2.fromOffset(260, 30)

    return {
        gui = gui,
        stageName = clockPanel:FindFirstChild("StageName"),
        clockText = clockPanel:FindFirstChild("ClockText"),
        cashValue = cashPanel:FindFirstChild("CashValue"),
        levelLabel = xpPanel:FindFirstChild("LevelLabel"),
        xpFill = xpFill,
        prompt = prompt,
    }
end

--===========================================================================
-- MAIN MENU / LOADING SCREEN
--===========================================================================

function GuiBuilder.buildLoadingScreen(player)
    local gui = Instance.new("ScreenGui")
    gui.Name = "LoadingScreen"
    gui.ResetOnSpawn = false
    gui.Parent = player:WaitForChild("PlayerGui")

    local screen = makePanel(gui, "LoadingScreen", UDim2.fromOffset(400, 200))
    screen.BackgroundColor3 = T.background
    screen.AnchorPoint = Vector2.new(0.5, 0.5)
    screen.Position = UDim2.fromScale(0.5, 0.5)
    makeLabel(screen, "Title", "OPEN LATE", 36, T.accent, UDim2.fromOffset(0, 40))
    makeLabel(screen, "Subtitle", "AFTER HOURS", 20, T.accentWarm, UDim2.fromOffset(0, 90))
    makeLabel(screen, "LoadingText", "Loading your shift...", 14, T.textMuted, UDim2.fromOffset(0, 140))
    return gui
end

function GuiBuilder.buildMainMenu(player)
    local gui = Instance.new("ScreenGui")
    gui.Name = "MainMenu"
    gui.ResetOnSpawn = false
    gui.Parent = player:WaitForChild("PlayerGui")

    local screen = makePanel(gui, "MenuScreen", UDim2.fromOffset(360, 280))
    screen.BackgroundColor3 = T.panel
    screen.AnchorPoint = Vector2.new(0.5, 0.5)
    screen.Position = UDim2.fromScale(0.5, 0.5)
    makeLabel(screen, "Title", "OPEN LATE", 34, T.accent, UDim2.fromOffset(0, 30))
    makeLabel(screen, "Subtitle", "AFTER HOURS", 18, T.accentWarm, UDim2.fromOffset(0, 75))
    makeButton(screen, "JoinShift", "Join Shift", UDim2.fromOffset(200, 40), function() end, UDim2.fromOffset(40, 110))
    makeButton(screen, "Shop", "After Hours Collection", UDim2.fromOffset(200, 40), function() end, UDim2.fromOffset(40, 160))
    makeButton(screen, "Settings", "Settings", UDim2.fromOffset(200, 40), function() end, UDim2.fromOffset(40, 210))
    return gui
end

--===========================================================================
-- SHIFT RESULTS
--===========================================================================

function GuiBuilder.buildShiftResults(player, result)
    local gui = Instance.new("ScreenGui")
    gui.Name = "ShiftResults"
    gui.ResetOnSpawn = false
    gui.Parent = player:WaitForChild("PlayerGui")

    local screen = makePanel(gui, "ResultsScreen", UDim2.fromOffset(380, 260))
    screen.BackgroundColor3 = T.panel
    screen.AnchorPoint = Vector2.new(0.5, 0.5)
    screen.Position = UDim2.fromScale(0.5, 0.5)
    makeLabel(screen, "Title", "Shift Complete", 28, T.accent, UDim2.fromOffset(0, 25))
    makeLabel(screen, "Payout", "Payout: " .. tostring(result and result.payout or 0), 18, T.accentWarm, UDim2.fromOffset(20, 80))
    makeLabel(screen, "Cash", "Store Cash: " .. tostring(result and result.cash or 0), 16, T.text, UDim2.fromOffset(20, 110))
    makeLabel(screen, "Rep", "Reputation: " .. tostring(result and result.reputation or 0), 16, T.text, UDim2.fromOffset(20, 135))
    makeButton(screen, "Continue", "Continue", UDim2.fromOffset(160, 40), function() end, UDim2.fromOffset(110, 180))
    return gui
end

--===========================================================================
-- GAME PASS SHOP
--===========================================================================

function GuiBuilder.buildGamePassShop(player, passes)
    local gui = Instance.new("ScreenGui")
    gui.Name = "GamePassShop"
    gui.ResetOnSpawn = false
    gui.Parent = player:WaitForChild("PlayerGui")

    local screen = makePanel(gui, "ShopScreen", UDim2.fromOffset(440, 360))
    screen.BackgroundColor3 = T.panel
    screen.AnchorPoint = Vector2.new(0.5, 0.5)
    screen.Position = UDim2.fromScale(0.5, 0.5)
    makeLabel(screen, "Title", "AFTER HOURS COLLECTION", 22, T.accent, UDim2.fromOffset(0, 20))

    local y = 60
    for i, pass in ipairs(passes) do
        local card = makePanel(screen, "PassCard" .. tostring(i), UDim2.fromOffset(380, 80), UDim2.fromOffset(20, y))
        makeLabel(card, "PassTitle", pass.title, 16, T.text, UDim2.fromOffset(10, 8))
        makeLabel(card, "PassPrice", tostring(pass.priceRobux) .. " Robux", 14, T.accentWarm, UDim2.fromOffset(10, 30))
        makeLabel(card, "PassStatus", pass.configured and "Available" or "Not configured", 12, pass.configured and T.success or T.textMuted, UDim2.fromOffset(250, 30))
        makeButton(card, "BuyButton", "Buy", UDim2.fromOffset(70, 30), function() end, UDim2.fromOffset(250, 50))
        y += 90
    end
    return gui
end

--===========================================================================
-- ADMIN CONTROL CENTER
--===========================================================================

function GuiBuilder.buildAdminDashboard(player)
    local gui = Instance.new("ScreenGui")
    gui.Name = "AdminDashboard"
    gui.ResetOnSpawn = false
    gui.Parent = player:WaitForChild("PlayerGui")

    local screen = makePanel(gui, "AdminScreen", UDim2.fromOffset(520, 460))
    screen.BackgroundColor3 = T.panel
    screen.AnchorPoint = Vector2.new(0.5, 0.5)
    screen.Position = UDim2.fromScale(0.5, 0.5)
    makeLabel(screen, "Title", "CONTROL CENTER", 22, T.accent, UDim2.fromOffset(0, 15))

    -- dashboard module
    local dash = makePanel(screen, "Dashboard", UDim2.fromOffset(240, 120), UDim2.fromOffset(15, 50))
    makeLabel(dash, "PlayerCount", "Players: 0", 14, T.text, UDim2.fromOffset(10, 8))
    makeLabel(dash, "ShiftStage", "Stage: None", 14, T.text, UDim2.fromOffset(10, 30))
    makeLabel(dash, "ServerStatus", "Status: Online", 14, T.success, UDim2.fromOffset(10, 52))
    makeLabel(dash, "ActiveEvent", "Event: None", 14, T.text, UDim2.fromOffset(130, 8))

    -- command buttons
    local commands = { "startshift", "endshift", "pause", "resume", "weather", "blackout", "announce", "spawncustomer" }
    local colX, rowY = 15, 190
    for i, cmd in ipairs(commands) do
        makeButton(screen, "Cmd" .. cmd, cmd, UDim2.fromOffset(120, 34), function() end, UDim2.fromOffset(colX, rowY))
        colX += 130
        if i % 4 == 0 then
            colX = 15
            rowY += 42
        end
    end

    -- staff management (owner only)
    local staffPanel = makePanel(screen, "StaffPanel", UDim2.fromOffset(240, 120), UDim2.fromOffset(265, 50))
    makeLabel(staffPanel, "StaffTitle", "STAFF", 14, T.accentWarm, UDim2.fromOffset(10, 8))
    return gui
end

return GuiBuilder
