
--[[
    GAMING OVERLAY - ULTIMATE PERFORMANCE
    Roblox Studio - LocalScript
    Design: Neon Red / Carbon Black / White
    Platform: PC + Mobile

    No Executor / No exploit API
]]

--==================================================
-- SERVICES
--==================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Stats = game:GetService("Stats")
local CollectionService = game:GetService("CollectionService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

--==================================================
-- CONFIG
--==================================================

local CONFIG = {
    Name = "GAMING OVERLAY",
    Version = "1.0",

    Red = Color3.fromRGB(255, 20, 42),
    DarkRed = Color3.fromRGB(100, 0, 15),
    Black = Color3.fromRGB(10, 10, 13),
    Panel = Color3.fromRGB(18, 17, 21),
    White = Color3.fromRGB(245, 245, 250),
    Gray = Color3.fromRGB(155, 155, 165),
    Green = Color3.fromRGB(45, 255, 55),
    Blue = Color3.fromRGB(160, 175, 255),

    UpdateRate = 0.5,
}

local State = {
    FPSBoost = false,
    FixLag = false,
    LowGraphics = false,
    MenuOpen = true,
    InfoOpen = false,
    ToolbarVisible = true,
    Running = true,
}

--==================================================
-- CLEAN OLD GUI
--==================================================

local Old = PlayerGui:FindFirstChild("UltimateGamingOverlay")
if Old then
    Old:Destroy()
end

--==================================================
-- GUI ROOT
--==================================================

local Screen = Instance.new("ScreenGui")
Screen.Name = "UltimateGamingOverlay"
Screen.IgnoreGuiInset = true
Screen.ResetOnSpawn = false
Screen.DisplayOrder = 100
Screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Screen.Parent = PlayerGui

local Root = Instance.new("Frame")
Root.Name = "Root"
Root.BackgroundTransparency = 1
Root.Size = UDim2.fromScale(1, 1)
Root.Parent = Screen

local Scale = Instance.new("UIScale")
Scale.Parent = Root

--==================================================
-- UI HELPERS
--==================================================

local function Corner(obj, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 8)
    c.Parent = obj
    return c
end

local function Stroke(obj, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color or CONFIG.Red
    s.Thickness = thickness or 1
    s.Transparency = transparency or 0
    s.Parent = obj
    return s
end

local function Frame(parent, name, size, position, color)
    local f = Instance.new("Frame")
    f.Name = name
    f.Size = size
    f.Position = position
    f.BackgroundColor3 = color or CONFIG.Panel
    f.BorderSizePixel = 0
    f.Parent = parent
    return f
end

local function Label(parent, text, size, position, font, color)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = text
    l.Size = size
    l.Position = position
    l.Font = font or Enum.Font.GothamBold
    l.TextColor3 = color or CONFIG.White
    l.TextSize = 13
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = parent
    return l
end

local function Button(parent, text, size, position)
    local b = Instance.new("TextButton")
    b.Text = text
    b.Size = size
    b.Position = position
    b.BackgroundColor3 = CONFIG.Panel
    b.TextColor3 = CONFIG.White
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.AutoButtonColor = true
    b.BorderSizePixel = 0
    b.Parent = parent
    return b
end

local function MakeDraggable(object, handle)
    local dragging = false
    local dragStart
    local startPosition

    handle = handle or object

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true
            dragStart = input.Position
            startPosition = object.Position
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end

        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then

            local delta = input.Position - dragStart

            object.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset + delta.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset + delta.Y
            )
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

--==================================================
-- RESPONSIVE
--==================================================

local Camera = workspace.CurrentCamera

local function UpdateScale()
    if not Camera then return end

    local viewport = Camera.ViewportSize

    local factor = math.min(
        viewport.X / 1100,
        viewport.Y / 700,
        1
    )

    Scale.Scale = math.clamp(factor, 0.55, 1)
end

UpdateScale()

if Camera then
    Camera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateScale)
end

--==================================================
-- LEFT TOOLBAR
--==================================================

local Toolbar = Frame(
    Root,
    "Toolbar",
    UDim2.fromOffset(58, 340),
    UDim2.new(0, 10, 0.5, -170),
    CONFIG.Black
)

Corner(Toolbar, 16)
Stroke(Toolbar, CONFIG.Red, 2)

local toolbarItems = {
    {"◈", "Gaming"},
    {"◉", "Mode"},
    {"▥", "Performance"},
    {"⚙", "Settings"},
}

for i, item in ipairs(toolbarItems) do
    local btn = Button(
        Toolbar,
        item[1],
        UDim2.new(1, -8, 0, 60),
        UDim2.fromOffset(4, 5 + (i - 1) * 64)
    )

    btn.TextSize = 27
    btn.BackgroundTransparency = 1

    btn.MouseButton1Click:Connect(function()
        if item[2] == "Gaming" then
            State.MenuOpen = not State.MenuOpen
        elseif item[2] == "Performance" then
            State.InfoOpen = not State.InfoOpen
        elseif item[2] == "Mode" then
            State.FPSBoost = not State.FPSBoost
        else
            State.MenuOpen = not State.MenuOpen
        end
    end)
end

local HideToolbar = Button(
    Toolbar,
    "›",
    UDim2.new(1, -8, 0, 32),
    UDim2.new(0, 4, 1, -35)
)

HideToolbar.TextSize = 28
HideToolbar.BackgroundTransparency = 1
HideToolbar.TextColor3 = CONFIG.Red

HideToolbar.MouseButton1Click:Connect(function()
    State.ToolbarVisible = false
end)

MakeDraggable(Toolbar)

--==================================================
-- GAMING MENU
--==================================================

local Menu = Frame(
    Root,
    "GamingMenu",
    UDim2.fromOffset(290, 445),
    UDim2.new(0, 100, 0.5, -222),
    CONFIG.Black
)

Corner(Menu, 17)
Stroke(Menu, CONFIG.Red, 2)

-- HEADER

local Header = Frame(
    Menu,
    "Header",
    UDim2.new(1, 0, 0, 72),
    UDim2.fromOffset(0, 0),
    Color3.fromRGB(13, 10, 13)
)

Corner(Header, 15)

local Logo = Label(
    Header,
    "◈",
    UDim2.fromOffset(55, 55),
    UDim2.fromOffset(12, 8)
)

Logo.TextSize = 38
Logo.TextColor3 = CONFIG.Red

local HeaderTitle = Label(
    Header,
    "GAMING OVERLAY",
    UDim2.fromOffset(190, 28),
    UDim2.fromOffset(75, 12)
)

HeaderTitle.TextSize = 17

Label(
    Header,
    "ROBLOX OPTIMIZATION",
    UDim2.fromOffset(190, 22),
    UDim2.fromOffset(76, 36),
    Enum.Font.Gotham,
    CONFIG.Gray
)

local CloseMenu = Button(
    Header,
    "×",
    UDim2.fromOffset(30, 35),
    UDim2.new(1, -38, 0, 15)
)

CloseMenu.TextColor3 = CONFIG.Red
CloseMenu.TextSize = 30
CloseMenu.BackgroundTransparency = 1

CloseMenu.MouseButton1Click:Connect(function()
    State.MenuOpen = false
end)

--==================================================
-- MENU CONTENT
--==================================================

local Content = Frame(
    Menu,
    "Content",
    UDim2.new(1, -18, 0, 320),
    UDim2.fromOffset(9, 80),
    Color3.fromRGB(10, 10, 13)
)

Content.BackgroundTransparency = 1

local function CreateToggle(title, subtitle, icon, order, callback)
    local row = Frame(
        Content,
        title,
        UDim2.new(1, 0, 0, 54),
        UDim2.fromOffset(0, (order - 1) * 58),
        Color3.fromRGB(20, 18, 22)
    )

    Corner(row, 11)
    Stroke(row, CONFIG.Red, 1, 0.3)

    local iconLabel = Label(
        row,
        icon,
        UDim2.fromOffset(48, 48),
        UDim2.fromOffset(10, 3)
    )

    iconLabel.TextSize = 27
    iconLabel.TextColor3 = CONFIG.Red

    Label(
        row,
        title,
        UDim2.fromOffset(145, 24),
        UDim2.fromOffset(65, 5)
    ).TextSize = 14

    Label(
        row,
        subtitle,
        UDim2.fromOffset(145, 20),
        UDim2.fromOffset(65, 28),
        Enum.Font.Gotham,
        CONFIG.Gray
    )

    local toggle = Button(
        row,
        "",
        UDim2.fromOffset(45, 25),
        UDim2.new(1, -57, 0.5, -12)
    )

    Corner(toggle, 20)

    local knob = Frame(
        toggle,
        "Knob",
        UDim2.fromOffset(19, 19),
        UDim2.fromOffset(3, 3),
        CONFIG.White
    )

    Corner(knob, 20)

    local enabled = false

    local function Update()
        toggle.BackgroundColor3 =
            enabled and CONFIG.Red
            or Color3.fromRGB(65, 65, 70)

        knob.Position = enabled
            and UDim2.new(1, -22, 0, 3)
            or UDim2.fromOffset(3, 3)
    end

    toggle.MouseButton1Click:Connect(function()
        enabled = not enabled
        Update()
        callback(enabled)
    end)

    Update()

    return {
        Set = function(value)
            enabled = value
            Update()
        end
    }
end

--==================================================
-- EFFECT OPTIMIZATION
--==================================================

local savedEffects = {}

local function SetTaggedEffects(enabled)
    for _, object in ipairs(
        CollectionService:GetTagged("OverlayLowGraphics")
    ) do

        if object.Parent and object:IsA("ParticleEmitter")
        or object:IsA("Trail")
        or object:IsA("Beam")
        or object:IsA("Smoke")
        or object:IsA("Fire")
        or object:IsA("Sparkles") then

            if savedEffects[object] == nil then
                savedEffects[object] = object.Enabled
            end

            object.Enabled = not enabled
        end
    end

    if not enabled then
        for object, original in pairs(savedEffects) do
            if object.Parent then
                object.Enabled = original
            end
        end

        table.clear(savedEffects)
    end
end

--==================================================
-- TOGGLES
--==================================================

CreateToggle(
    "FPS BOOST",
    "Tăng hiệu suất giao diện",
    "🚀",
    1,
    function(value)
        State.FPSBoost = value
    end
)

CreateToggle(
    "FIX LAG",
    "Giảm tác vụ không cần thiết",
    "ϟ",
    2,
    function(value)
        State.FixLag = value

        if value then
            SetTaggedEffects(true)
        else
            if not State.LowGraphics then
                SetTaggedEffects(false)
            end
        end
    end
)

CreateToggle(
    "LOW GRAPHICS",
    "Giảm hiệu ứng tùy chọn",
    "▣",
    3,
    function(value)
        State.LowGraphics = value

        SetTaggedEffects(
            value or State.FixLag
        )
    end
)

local function CreateMenuButton(title, subtitle, icon, order, callback)
    local row = Frame(
        Content,
        title,
        UDim2.new(1, 0, 0, 48),
        UDim2.fromOffset(0, 174 + (order - 1) * 53),
        Color3.fromRGB(20, 18, 22)
    )

    Corner(row, 10)
    Stroke(row, CONFIG.Red, 1, 0.35)

    Label(
        row,
        icon,
        UDim2.fromOffset(45, 45),
        UDim2.fromOffset(9, 2)
    ).TextSize = 25

    Label(
        row,
        title,
        UDim2.fromOffset(170, 22),
        UDim2.fromOffset(58, 4)
    )

    Label(
        row,
        subtitle,
        UDim2.fromOffset(170, 18),
        UDim2.fromOffset(58, 25),
        Enum.Font.Gotham,
        CONFIG.Gray
    )

    local arrow = Button(
        row,
        "›",
        UDim2.fromOffset(35, 42),
        UDim2.new(1, -38, 0, 3)
    )

    arrow.BackgroundTransparency = 1
    arrow.TextSize = 30

    arrow.MouseButton1Click:Connect(callback)
    row.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch then
            callback()
        end
    end)
end

CreateMenuButton(
    "NETWORK MONITOR",
    "Theo dõi mạng",
    "◉",
    1,
    function()
        State.InfoOpen = true
    end
)

CreateMenuButton(
    "SCRIPT MANAGER",
    "Quản lý Script",
    "▤",
    2,
    function()
        State.InfoOpen = true
    end
)

CreateMenuButton(
    "DEVICE MONITOR",
    "Theo dõi thiết bị",
    "▦",
    3,
    function()
        State.InfoOpen = true
    end
)

--==================================================
-- GAME MODE FOOTER
--==================================================

local Footer = Frame(
    Menu,
    "GameMode",
    UDim2.new(1, -8, 0, 49),
    UDim2.new(0, 4, 1, -53),
    Color3.fromRGB(22, 12, 16)
)

Label(
    Footer,
    "◈",
    UDim2.fromOffset(55, 45),
    UDim2.fromOffset(12, 0)
).TextSize = 36

local ModeTitle = Label(
    Footer,
    "GAME MODE",
    UDim2.fromOffset(180, 22),
    UDim2.fromOffset(70, 4)
)

ModeTitle.TextColor3 = CONFIG.Red

Label(
    Footer,
    "ULTRA PERFORMANCE",
    UDim2.fromOffset(180, 19),
    UDim2.fromOffset(70, 25),
    Enum.Font.Gotham,
    CONFIG.Gray
)

MakeDraggable(Menu, Header)

--==================================================
-- SYSTEM INFORMATION
--==================================================

local Info = Frame(
    Root,
    "SystemInformation",
    UDim2.fromOffset(490, 320),
    UDim2.new(1, -510, 0.5, -160),
    CONFIG.Black
)

Corner(Info, 17)
Stroke(Info, CONFIG.Red, 2)

-- HEADER

local InfoHeader = Frame(
    Info,
    "InfoHeader",
    UDim2.new(1, 0, 0, 52),
    UDim2.fromOffset(0, 0),
    Color3.fromRGB(15, 12, 15)
)

Corner(InfoHeader, 15)

Label(
    InfoHeader,
    "▥",
    UDim2.fromOffset(45, 45),
    UDim2.fromOffset(12, 2)
).TextSize = 29

Label(
    InfoHeader,
    "SYSTEM INFORMATION",
    UDim2.fromOffset(290, 40),
    UDim2.fromOffset(60, 6)
).TextSize = 18

local CloseInfo = Button(
    InfoHeader,
    "×",
    UDim2.fromOffset(40, 42),
    UDim2.new(1, -47, 0, 3)
)

CloseInfo.BackgroundTransparency = 1
CloseInfo.TextColor3 = CONFIG.Red
CloseInfo.TextSize = 31

CloseInfo.MouseButton1Click:Connect(function()
    State.InfoOpen = false
end)

--==================================================
-- INFORMATION CARDS
--==================================================

local Values = {}

local function CreateCard(name, icon, x, y, w, h)
    local card = Frame(
        Info,
        name,
        UDim2.fromOffset(w, h),
        UDim2.fromOffset(x, y),
        Color3.fromRGB(18, 17, 22)
    )

    Corner(card, 12)
    Stroke(card, CONFIG.Red, 1, 0.25)

    local iconLabel = Label(
        card,
        icon,
        UDim2.fromOffset(42, 43),
        UDim2.fromOffset(10, 10)
    )

    iconLabel.TextSize = 27
    iconLabel.TextColor3 = CONFIG.Blue

    Label(
        card,
        name,
        UDim2.fromOffset(w - 60, 25),
        UDim2.fromOffset(55, 10)
    ).TextSize = 13

    local value = Label(
        card,
        "--",
        UDim2.fromOffset(w - 22, 43),
        UDim2.fromOffset(55, 34)
    )

    value.TextSize = 24

    Values[name] = value

    return card
end

CreateCard("FPS", "▣", 10, 60, 150, 105)
CreateCard("NETWORK", "◉", 166, 60, 154, 105)
CreateCard("SCRIPT STATUS", "</>", 326, 60, 154, 105)

CreateCard("CPU USAGE", "▦", 10, 171, 150, 87)
CreateCard("TEMPERATURE", "♨", 166, 171, 154, 87)
CreateCard("MEMORY (RAM)", "▤", 326, 171, 154, 87)

--==================================================
-- PERFORMANCE FOOTER
--==================================================

local Performance = Frame(
    Info,
    "Performance",
    UDim2.new(1, -20, 0, 48),
    UDim2.fromOffset(10, 265),
    Color3.fromRGB(18, 17, 22)
)

Corner(Performance, 10)

local PerformanceIcon = Label(
    Performance,
    "✔",
    UDim2.fromOffset(45, 43),
    UDim2.fromOffset(10, 2)
)

PerformanceIcon.TextSize = 29
PerformanceIcon.TextColor3 = CONFIG.Green

Label(
    Performance,
    "PERFORMANCE",
    UDim2.fromOffset(170, 19),
    UDim2.fromOffset(57, 3)
)

local PerformanceValue = Label(
    Performance,
    "Calculating...",
    UDim2.fromOffset(180, 25),
    UDim2.fromOffset(57, 21)
)

PerformanceValue.TextColor3 = CONFIG.Green
PerformanceValue.TextSize = 18

local BarBackground = Frame(
    Performance,
    "BarBackground",
    UDim2.fromOffset(120, 13),
    UDim2.new(1, -132, 0.5, -6),
    Color3.fromRGB(55, 55, 60)
)

Corner(BarBackground, 8)

local BarFill = Frame(
    BarBackground,
    "BarFill",
    UDim2.fromScale(0.5, 1),
    UDim2.fromScale(0, 0),
    CONFIG.Green
)

Corner(BarFill, 8)

MakeDraggable(Info, InfoHeader)

--==================================================
-- DEVICE / NETWORK DATA
--==================================================

local function GetPing()
    local success, result = pcall(function()
        local network = Stats.Network
        local item = network.ServerStatsItem["Data Ping"]

        return item:GetValue()
    end)

    if success and typeof(result) == "number" then
        return math.floor(result)
    end

    return nil
end

local function GetMemory()
    local success, result = pcall(function()
        return Stats:GetTotalMemoryUsageMb()
    end)

    if success and typeof(result) == "number" then
        return math.floor(result)
    end

    return nil
end

--==================================================
-- FPS COUNTER
--==================================================

local fps = 0
local frameCount = 0
local elapsed = 0

local updateConnection

updateConnection = RunService.RenderStepped:Connect(function(dt)
    if not State.Running then return end

    frameCount += 1
    elapsed += dt

    if elapsed >= 0.5 then
        fps = math.floor(frameCount / elapsed + 0.5)

        frameCount = 0
        elapsed = 0
    end
end)

--==================================================
-- UPDATE SYSTEM INFORMATION
--==================================================

local function UpdateInformation()
    if not State.InfoOpen then return end

    -- FPS
    Values["FPS"].Text = tostring(fps)

    -- NETWORK
    local ping = GetPing()

    if ping then
        Values["NETWORK"].Text = ping .. " ms"
        Values["NETWORK"].TextColor3 =
            ping < 100 and CONFIG.Green or CONFIG.Red
    else
        Values["NETWORK"].Text = "N/A"
    end

    -- SCRIPT STATUS
    Values["SCRIPT STATUS"].Text = "Running"
    Values["SCRIPT STATUS"].TextColor3 = CONFIG.Green

    -- CPU
    Values["CPU USAGE"].Text = "N/A"

    -- TEMPERATURE
    Values["TEMPERATURE"].Text = "N/A"

    -- MEMORY
    local memory = GetMemory()

    if memory then
        Values["MEMORY (RAM)"].Text = memory .. " MB"
    else
        Values["MEMORY (RAM)"].Text = "N/A"
    end

    -- PERFORMANCE ESTIMATE
    local score = math.clamp(fps / 60, 0, 1)

    BarFill.Size = UDim2.fromScale(score, 1)

    if fps >= 55 then
        PerformanceValue.Text = "Excellent"
        PerformanceValue.TextColor3 = CONFIG.Green

    elseif fps >= 30 then
        PerformanceValue.Text = "Good"
        PerformanceValue.TextColor3 = Color3.fromRGB(255, 210, 50)

    else
        PerformanceValue.Text = "Low"
        PerformanceValue.TextColor3 = CONFIG.Red
    end
end

--==================================================
-- UI VISIBILITY
--==================================================

local function RefreshUI()
    Toolbar.Visible = State.ToolbarVisible
    Menu.Visible = State.MenuOpen
    Info.Visible = State.InfoOpen
end

local refreshConnection

refreshConnection = RunService.Heartbeat:Connect(function()
    if not State.Running then return end

    RefreshUI()
end)

--==================================================
-- CONTROL PANEL
--==================================================

local FloatingButton = Button(
    Root,
    "◈",
    UDim2.fromOffset(48, 48),
    UDim2.new(0, 12, 1, -65)
)

FloatingButton.BackgroundColor3 = CONFIG.Black
FloatingButton.TextColor3 = CONFIG.Red
FloatingButton.TextSize = 27

Corner(FloatingButton, 12)
Stroke(FloatingButton, CONFIG.Red, 2)

FloatingButton.MouseButton1Click:Connect(function()
    State.ToolbarVisible = true
    State.MenuOpen = not State.MenuOpen
end)

MakeDraggable(FloatingButton)

--==================================================
-- UPDATE LOOP
--==================================================

local updateElapsed = 0

local informationConnection

informationConnection = RunService.Heartbeat:Connect(function(dt)
    if not State.Running then return end

    updateElapsed += dt

    if updateElapsed >= CONFIG.UpdateRate then
        updateElapsed = 0
        UpdateInformation()
    end
end)

--==================================================
-- CLEANUP
--==================================================

Screen.Destroying:Connect(function()
    State.Running = false

    if updateConnection then
        updateConnection:Disconnect()
    end

    if refreshConnection then
        refreshConnection:Disconnect()
    end

    if informationConnection then
        informationConnection:Disconnect()
    end

    SetTaggedEffects(false)
end)

print("[GAMING OVERLAY] Loaded successfully")
