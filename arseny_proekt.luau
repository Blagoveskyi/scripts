-- ArsenyProekt v9 | Deagle Arena (Mobile Delta Executor)
-- Fixes: Instant Respawn ESP/Aim Tracking (no drop after spawn protection), Last-Priority 3rd Person (kills 1st-person arms),
-- Dynamic Cosmetics Changer Grid (scans ReplicatedStorage/StarterPack models with ViewportFrame preview + close button),
-- Custom Morphs (with UGC AssetId loader support), Spinbot, Rage/Legit + Silent Aim, Unhook

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPack = game:GetService("StarterPack")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Config = {
    -- AIM
    Aimbot = true,
    AimMode = "Rage",
    SilentAim = true,
    TriggerBot = true,
    TriggerDelay = 0.05,
    VisibleCheck = true,
    SpawnCheck = true,
    TeamCheck = true,
    ShowFOV = true,
    FOVRadius = 140,
    LegitSmooth = 0.25,
    TargetPart = "Head",

    -- RAGE / HVH
    Spinbot = false,
    SpinSpeed = 35,
    ThirdPerson = false,
    ThirdPersonDist = 11,

    -- MORPHS
    MorphEnabled = false,
    MorphCharacter = "Shrek",
    CustomUGCId = "", -- Сюда можно вставить любой AssetId аксессуара/головы из каталога Roblox

    -- VISUALS
    ESP = true,
    EnemiesOnly = true,
    Chams = true,
    Box2D = true,
    Tracers = false,
    NamesESP = true,
    HealthESP = true,

    -- SKINS / COSMETICS CHANGER
    SkinEnabled = false,
    SkinPreset = "Ruby",
    SelectedGameSkinModel = nil, -- Выбранная 3D-модель скина из игры
    ButterflyKnife = false,
    Gloves = false,
    KillEffect = true,

    -- MISC
    SpeedHack = false,
    SpeedValue = 28,
    Bhop = false,
    RapidFire = false
}

local Connections = {}
local EspCache = {}
local TrackedHumanoids = {}
local KilledDebounce = {}
local FovCircle = nil
local IsUnloaded = false
local SilentTargetPart = nil
local SpinAngle = 0
local AppliedMorphKey = ""

-- 1. Очистка предыдущих копий
local GUI_NAME = "ArsenyProekt_V9"
local guiParent = (gethui and gethui()) or CoreGui
for _, child in ipairs(guiParent:GetChildren()) do
    if string.find(child.Name, "ArsenyProekt") then
        child:Destroy()
    end
end

local hasDrawing = (typeof(Drawing) == "table" or typeof(Drawing) == "function")

-- 2. FOV-круг
if hasDrawing then
    pcall(function()
        FovCircle = Drawing.new("Circle")
        FovCircle.Thickness = 1.5
        FovCircle.NumSides = 48
        FovCircle.Radius = Config.FOVRadius
        FovCircle.Filled = false
        FovCircle.Color = Color3.fromRGB(240, 35, 75)
        FovCircle.Visible = Config.ShowFOV
    end)
end

-- 3. Silent Aim Hook
if hookfunction and newcclosure and checkcaller then
    pcall(function()
        local oldRaycast
        oldRaycast = hookfunction(Workspace.Raycast, newcclosure(function(self, origin, direction, params)
            if not IsUnloaded and Config.SilentAim and SilentTargetPart and SilentTargetPart.Parent and not checkcaller() then
                if self == Workspace and typeof(origin) == "Vector3" and typeof(direction) == "Vector3" then
                    local camPos = Camera and Camera.CFrame.Position
                    if camPos and (origin - camPos).Magnitude < 22 then
                        local newDir = (SilentTargetPart.Position - origin).Unit * direction.Magnitude
                        return oldRaycast(self, origin, newDir, params)
                    end
                end
            end
            return oldRaycast(self, origin, direction, params)
        end))
    end)
end

-- 4. Главный ScreenGui
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = guiParent

local function makeMobileDraggable(dragHandle, targetFrame)
    local dragging = false
    local dragInput, dragStart, startPos

    local c1 = dragHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = targetFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    local c2 = dragHandle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement then
            dragInput = input
        end
    end)

    local c3 = UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            targetFrame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y
            )
        end
    end)

    table.insert(Connections, c1)
    table.insert(Connections, c2)
    table.insert(Connections, c3)
end

-- 5. Отдельное всплывающее окно Cosmetics Changer (как на скриншоте, с сеткой 3D-моделей и кнопкой закрытия)
local CosmeticsWindow = Instance.new("Frame")
CosmeticsWindow.Name = "CosmeticsWindow"
CosmeticsWindow.Size = UDim2.new(0, 440, 0, 275)
CosmeticsWindow.Position = UDim2.new(0.5, -220, 0.5, -137)
CosmeticsWindow.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
CosmeticsWindow.BorderSizePixel = 0
CosmeticsWindow.Visible = false
CosmeticsWindow.ZIndex = 20
CosmeticsWindow.Parent = ScreenGui

local CosStroke = Instance.new("UIStroke")
CosStroke.Color = Color3.fromRGB(85, 85, 95)
CosStroke.Thickness = 1.5
CosStroke.Parent = CosmeticsWindow

local CosHeader = Instance.new("Frame")
CosHeader.Size = UDim2.new(1, 0, 0, 28)
CosHeader.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
CosHeader.BorderSizePixel = 0
CosHeader.Active = true
CosHeader.ZIndex = 21
CosHeader.Parent = CosmeticsWindow
makeMobileDraggable(CosHeader, CosmeticsWindow)

local CosTitle = Instance.new("TextLabel")
CosTitle.Size = UDim2.new(1, -40, 1, 0)
CosTitle.Position = UDim2.new(0, 10, 0, 0)
CosTitle.BackgroundTransparency = 1
CosTitle.Text = "ArsenyProekt - Cosmetics Changer (Deagle Arena)"
CosTitle.TextColor3 = Color3.fromRGB(235, 235, 240)
CosTitle.Font = Enum.Font.Code
CosTitle.TextSize = 12
CosTitle.TextXAlignment = Enum.TextXAlignment.Left
CosTitle.ZIndex = 22
CosTitle.Parent = CosHeader

local CosCloseBtn = Instance.new("TextButton")
CosCloseBtn.Size = UDim2.new(0, 26, 0, 22)
CosCloseBtn.Position = UDim2.new(1, -30, 0, 3)
CosCloseBtn.BackgroundColor3 = Color3.fromRGB(215, 30, 60)
CosCloseBtn.Text = "X"
CosCloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CosCloseBtn.Font = Enum.Font.GothamBlack
CosCloseBtn.TextSize = 12
CosCloseBtn.ZIndex = 22
CosCloseBtn.Parent = CosHeader
local ccCorner = Instance.new("UICorner")
ccCorner.CornerRadius = UDim.new(0, 4)
ccCorner.Parent = CosCloseBtn

CosCloseBtn.MouseButton1Click:Connect(function()
    CosmeticsWindow.Visible = false
end)

local SearchBox = Instance.new("TextBox")
SearchBox.Size = UDim2.new(1, -16, 0, 24)
SearchBox.Position = UDim2.new(0, 8, 0, 34)
SearchBox.BackgroundColor3 = Color3.fromRGB(14, 14, 17)
SearchBox.BorderColor3 = Color3.fromRGB(60, 60, 70)
SearchBox.PlaceholderText = "cosmetic filter (поиск скина из игры)..."
SearchBox.Text = ""
SearchBox.TextColor3 = Color3.fromRGB(230, 230, 235)
SearchBox.PlaceholderColor3 = Color3.fromRGB(120, 120, 130)
SearchBox.Font = Enum.Font.Code
SearchBox.TextSize = 11
SearchBox.TextXAlignment = Enum.TextXAlignment.Left
SearchBox.ClearTextOnFocus = false
SearchBox.ZIndex = 21
SearchBox.Parent = CosmeticsWindow

local SkinsScroll = Instance.new("ScrollingFrame")
SkinsScroll.Size = UDim2.new(1, -16, 1, -68)
SkinsScroll.Position = UDim2.new(0, 8, 0, 62)
SkinsScroll.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
SkinsScroll.BorderColor3 = Color3.fromRGB(55, 55, 65)
SkinsScroll.ScrollBarThickness = 5
SkinsScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
SkinsScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
SkinsScroll.ZIndex = 21
SkinsScroll.Parent = CosmeticsWindow

local GridLayout = Instance.new("UIGridLayout")
GridLayout.CellSize = UDim2.new(0, 78, 0, 82)
GridLayout.CellPadding = UDim2.new(0, 5, 0, 5)
GridLayout.SortOrder = Enum.SortOrder.LayoutOrder
GridLayout.Parent = SkinsScroll

-- Сканирование всех моделей оружия/скинов внутри ReplicatedStorage и StarterPack игры
local function scanGameWeaponSkins()
    local found = {}
    local seenNames = {}

    local function checkContainer(rootContainer)
        if not rootContainer then return end
        for _, obj in ipairs(rootContainer:GetDescendants()) do
            if (obj:IsA("Model") or obj:IsA("Tool")) and not seenNames[obj.Name] then
                -- Проверяем, есть ли внутри MeshPart или Part (похоже на оружие/скин)
                local hasMesh = false
                local partCount = 0
                for _, d in ipairs(obj:GetDescendants()) do
                    if d:IsA("MeshPart") or d:IsA("SpecialMesh") then
                        hasMesh = true
                    end
                    if d:IsA("BasePart") then
                        partCount += 1
                    end
                end
                if hasMesh and partCount >= 1 and partCount <= 35 then
                    local low = string.lower(obj.Name)
                    if not string.find(low, "map") and not string.find(low, "lobby") and not string.find(low, "character") then
                        seenNames[obj.Name] = true
                        table.insert(found, obj)
                    end
                end
            end
        end
    end

    checkContainer(ReplicatedStorage)
    checkContainer(StarterPack)
    return found
end

local function populateCosmeticsGrid(filterText)
    for _, child in ipairs(SkinsScroll:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    local query = string.lower(filterText or "")

    -- Карточка 0: Default (сброс скина)
    local defBtn = Instance.new("TextButton")
    defBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
    defBtn.BorderColor3 = Color3.fromRGB(75, 75, 85)
    defBtn.Text = "Default\n(Сброс)"
    defBtn.TextColor3 = Color3.fromRGB(220, 220, 225)
    defBtn.Font = Enum.Font.Code
    defBtn.TextSize = 10
    defBtn.ZIndex = 22
    defBtn.Parent = SkinsScroll
    defBtn.MouseButton1Click:Connect(function()
        Config.SelectedGameSkinModel = nil
        Config.SkinEnabled = false
    end)

    local models = scanGameWeaponSkins()
    for _, modelObj in ipairs(models) do
        if query == "" or string.find(string.lower(modelObj.Name), query, 1, true) then
            local card = Instance.new("TextButton")
            card.BackgroundColor3 = Color3.fromRGB(26, 26, 32)
            card.BorderColor3 = (Config.SelectedGameSkinModel == modelObj) and Color3.fromRGB(240, 35, 75) or Color3.fromRGB(65, 65, 75)
            card.Text = ""
            card.ZIndex = 22
            card.Parent = SkinsScroll

            -- 3D-превью модели прямо в ячейке (ViewportFrame)
            local vp = Instance.new("ViewportFrame")
            vp.Size = UDim2.new(1, -6, 1, -22)
            vp.Position = UDim2.new(0, 3, 0, 2)
            vp.BackgroundTransparency = 1
            vp.ZIndex = 23
            vp.Parent = card

            pcall(function()
                local clone = modelObj:Clone()
                clone.Parent = vp
                local cf, size = clone:GetBoundingBox()
                local maxDim = math.max(size.X, size.Y, size.Z, 1)
                local vpCam = Instance.new("Camera")
                vpCam.CFrame = CFrame.new(cf.Position + Vector3.new(maxDim * 0.9, maxDim * 0.45, maxDim * 0.9), cf.Position)
                vpCam.Parent = vp
                vp.CurrentCamera = vpCam
            end)

            local nameLbl = Instance.new("TextLabel")
            nameLbl.Size = UDim2.new(1, -4, 0, 18)
            nameLbl.Position = UDim2.new(0, 2, 1, -19)
            nameLbl.BackgroundTransparency = 1
            nameLbl.Text = modelObj.Name
            nameLbl.TextColor3 = Color3.fromRGB(235, 235, 240)
            nameLbl.Font = Enum.Font.Code
            nameLbl.TextSize = 9
            nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
            nameLbl.ZIndex = 23
            nameLbl.Parent = card

            card.MouseButton1Click:Connect(function()
                Config.SelectedGameSkinModel = modelObj
                Config.SkinEnabled = true
                populateCosmeticsGrid(SearchBox.Text)
            end)
        end
    end
end

SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
    populateCosmeticsGrid(SearchBox.Text)
end)

-- 6. Основное меню чита
local MiniIcon = Instance.new("TextButton")
MiniIcon.Name = "MiniIcon"
MiniIcon.Size = UDim2.new(0, 44, 0, 44)
MiniIcon.Position = UDim2.new(0.03, 0, 0.18, 0)
MiniIcon.BackgroundColor3 = Color3.fromRGB(32, 10, 18)
MiniIcon.Text = "AP"
MiniIcon.TextColor3 = Color3.fromRGB(240, 35, 75)
MiniIcon.Font = Enum.Font.GothamBlack
MiniIcon.TextSize = 15
MiniIcon.Visible = false
MiniIcon.AutoButtonColor = false
MiniIcon.Parent = ScreenGui

local MiniCorner = Instance.new("UICorner")
MiniCorner.CornerRadius = UDim.new(1, 0)
MiniCorner.Parent = MiniIcon

local MiniStroke = Instance.new("UIStroke")
MiniStroke.Color = Color3.fromRGB(240, 35, 75)
MiniStroke.Thickness = 2
MiniStroke.Parent = MiniIcon

makeMobileDraggable(MiniIcon, MiniIcon)

local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 415, 0, 250)
MainFrame.Position = UDim2.new(0.5, -207, 0.10, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(22, 8, 14)
MainFrame.BorderSizePixel = 0
MainFrame.Active = false
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = MainFrame

local MainGradient = Instance.new("UIGradient")
MainGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(45, 10, 24)),
    ColorSequenceKeypoint.new(0.6, Color3.fromRGB(18, 6, 12)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 14, 32))
})
MainGradient.Rotation = 35
MainGradient.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(145, 22, 50)
MainStroke.Thickness = 1.3
MainStroke.Parent = MainFrame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 30)
Header.BackgroundTransparency = 1
Header.Active = true
Header.Parent = MainFrame
makeMobileDraggable(Header, MainFrame)

local BrandLabel = Instance.new("TextLabel")
BrandLabel.Size = UDim2.new(0, 180, 1, 0)
BrandLabel.Position = UDim2.new(0, 12, 0, 0)
BrandLabel.BackgroundTransparency = 1
BrandLabel.Text = "ArsenyProekt v9"
BrandLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
BrandLabel.Font = Enum.Font.GothamBlack
BrandLabel.TextSize = 14
BrandLabel.TextXAlignment = Enum.TextXAlignment.Left
BrandLabel.Active = false
BrandLabel.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 28, 0, 22)
MinBtn.Position = UDim2.new(1, -34, 0, 4)
MinBtn.BackgroundColor3 = Color3.fromRGB(235, 25, 65)
MinBtn.Text = "—"
MinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 13
MinBtn.Parent = Header

local MinCorner = Instance.new("UICorner")
MinCorner.CornerRadius = UDim.new(0, 6)
MinCorner.Parent = MinBtn

MinBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    MiniIcon.Visible = true
end)

MiniIcon.MouseButton1Click:Connect(function()
    MiniIcon.Visible = false
    MainFrame.Visible = true
end)

local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 88, 1, -36)
Sidebar.Position = UDim2.new(0, 8, 0, 32)
Sidebar.BackgroundTransparency = 1
Sidebar.Active = false
Sidebar.Parent = MainFrame

local SideList = Instance.new("UIListLayout")
SideList.Padding = UDim.new(0, 4)
SideList.SortOrder = Enum.SortOrder.LayoutOrder
SideList.Parent = Sidebar

local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -106, 1, -38)
ContentArea.Position = UDim2.new(0, 102, 0, 32)
ContentArea.BackgroundTransparency = 1
ContentArea.Active = false
ContentArea.Parent = MainFrame

local Pages = {}
local SideButtons = {}

local function selectTab(tabName)
    for name, page in pairs(Pages) do
        page.Visible = (name == tabName)
    end
    for name, btn in pairs(SideButtons) do
        if name == tabName then
            btn.BackgroundColor3 = Color3.fromRGB(238, 22, 65)
            btn.BackgroundTransparency = 0
        else
            btn.BackgroundTransparency = 1
        end
    end
end

local function createTab(name, order)
    local btn = Instance.new("TextButton")
    btn.LayoutOrder = order
    btn.Size = UDim2.new(1, 0, 0, 25)
    btn.BackgroundColor3 = Color3.fromRGB(238, 22, 65)
    btn.BackgroundTransparency = 1
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.Parent = Sidebar

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 6)
    c.Parent = btn

    local page = Instance.new("Frame")
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.Active = false
    page.Parent = ContentArea

    Pages[name] = page
    SideButtons[name] = btn

    btn.MouseButton1Click:Connect(function()
        selectTab(name)
    end)

    return page
end

local function addCheckbox(parent, col, row, text, initialVal, callback)
    local holder = Instance.new("TextButton")
    holder.Size = UDim2.new(0.49, 0, 0, 24)
    holder.Position = UDim2.new(col == 1 and 0 or 0.50, 0, 0, (row - 1) * 26)
    holder.BackgroundTransparency = 1
    holder.Text = ""
    holder.Parent = parent

    local box = Instance.new("Frame")
    box.Size = UDim2.new(0, 16, 0, 16)
    box.Position = UDim2.new(0, 0, 0.5, -8)
    box.BackgroundColor3 = Color3.fromRGB(45, 15, 25)
    box.BorderSizePixel = 0
    box.Active = false
    box.Parent = holder

    local bc = Instance.new("UICorner")
    bc.CornerRadius = UDim.new(0, 4)
    bc.Parent = box

    local check = Instance.new("TextLabel")
    check.Size = UDim2.new(1, 0, 1, 0)
    check.BackgroundTransparency = 1
    check.Text = initialVal and "✓" or ""
    check.TextColor3 = Color3.fromRGB(245, 30, 75)
    check.Font = Enum.Font.GothamBlack
    check.TextSize = 14
    check.Active = false
    check.Parent = box

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -22, 1, 0)
    lbl.Position = UDim2.new(0, 22, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(240, 240, 245)
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Active = false
    lbl.Parent = holder

    local state = initialVal
    holder.MouseButton1Click:Connect(function()
        state = not state
        check.Text = state and "✓" or ""
        callback(state)
    end)
    return holder
end

local function addActionButton(parent, col, row, text, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.48, 0, 0, 24)
    btn.Position = UDim2.new(col == 1 and 0 or 0.51, 0, 0, (row - 1) * 26)
    btn.BackgroundColor3 = Color3.fromRGB(238, 22, 65)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10
    btn.Parent = parent
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5)
    c.Parent = btn

    btn.MouseButton1Click:Connect(function()
        callback(btn)
    end)
    return btn
end

local function clearMorphParts(char)
    if not char then return end
    for _, inst in ipairs(char:GetDescendants()) do
        if inst.Name == "AP_MorphPart" or inst.Name == "AP_UGCAccessory" then
            inst:Destroy()
        end
    end
    AppliedMorphKey = ""
end

-- Вкладка 1: AIM
local AimPage = createTab("AIM", 1)
addCheckbox(AimPage, 1, 1, "Enable Aimbot", Config.Aimbot, function(v) Config.Aimbot = v end)
addCheckbox(AimPage, 1, 2, "Silent Aim", Config.SilentAim, function(v) Config.SilentAim = v end)
addCheckbox(AimPage, 1, 3, "TriggerBot", Config.TriggerBot, function(v) Config.TriggerBot = v end)
addCheckbox(AimPage, 1, 4, "VisibleCheck", Config.VisibleCheck, function(v) Config.VisibleCheck = v end)
addCheckbox(AimPage, 1, 5, "SpawnCheck", Config.SpawnCheck, function(v) Config.SpawnCheck = v end)
addCheckbox(AimPage, 2, 4, "TeamCheck", Config.TeamCheck, function(v) Config.TeamCheck = v end)
addCheckbox(AimPage, 2, 5, "Show FOV", Config.ShowFOV, function(v) Config.ShowFOV = v end)

addActionButton(AimPage, 2, 1, "Mode: " .. Config.AimMode, function(btn)
    Config.AimMode = (Config.AimMode == "Legit") and "Rage" or "Legit"
    btn.Text = "Mode: " .. Config.AimMode
end)

addActionButton(AimPage, 2, 2, "Bone: Head", function(btn)
    Config.TargetPart = (Config.TargetPart == "Head") and "HumanoidRootPart" or "Head"
    btn.Text = "Bone: " .. (Config.TargetPart == "Head" and "Head" or "Body")
end)

addActionButton(AimPage, 2, 3, "FOV: " .. Config.FOVRadius, function(btn)
    local sizes = {90, 140, 200, 300}
    local nextIdx = 1
    for i, s in ipairs(sizes) do
        if s == Config.FOVRadius then
            nextIdx = (i % #sizes) + 1
            break
        end
    end
    Config.FOVRadius = sizes[nextIdx]
    btn.Text = "FOV: " .. Config.FOVRadius
end)

-- Вкладка 2: RAGE HVH
local RagePage = createTab("RAGE HVH", 2)
addCheckbox(RagePage, 1, 1, "Spinbot (Крутилка)", Config.Spinbot, function(v)
    Config.Spinbot = v
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then hum.AutoRotate = not v end
end)
addCheckbox(RagePage, 1, 2, "3rd Person (3 лицо)", Config.ThirdPerson, function(v)
    Config.ThirdPerson = v
    if not v then
        LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
        LocalPlayer.CameraMinZoomDistance = 0.5
        LocalPlayer.CameraMaxZoomDistance = 0.5
    end
end)
addCheckbox(RagePage, 1, 3, "SpeedHack", Config.SpeedHack, function(v) Config.SpeedHack = v end)
addCheckbox(RagePage, 1, 4, "Auto Bhop", Config.Bhop, function(v) Config.Bhop = v end)
addCheckbox(RagePage, 1, 5, "Rapid Fire", Config.RapidFire, function(v) Config.RapidFire = v end)

addActionButton(RagePage, 2, 1, "Spin Speed: " .. Config.SpinSpeed, function(btn)
    local sp = {15, 35, 65, 110}
    local nextIdx = 1
    for i, s in ipairs(sp) do
        if s == Config.SpinSpeed then
            nextIdx = (i % #sp) + 1
            break
        end
    end
    Config.SpinSpeed = sp[nextIdx]
    btn.Text = "Spin Speed: " .. Config.SpinSpeed
end)

addActionButton(RagePage, 2, 2, "3P Dist: " .. Config.ThirdPersonDist, function(btn)
    local dists = {8, 11, 16, 22}
    local nextIdx = 1
    for i, d in ipairs(dists) do
        if d == Config.ThirdPersonDist then
            nextIdx = (i % #dists) + 1
            break
        end
    end
    Config.ThirdPersonDist = dists[nextIdx]
    btn.Text = "3P Dist: " .. Config.ThirdPersonDist
end)

addActionButton(RagePage, 2, 3, "Speed: " .. Config.SpeedValue, function(btn)
    local speeds = {22, 28, 36, 48}
    local nextIdx = 1
    for i, s in ipairs(speeds) do
        if s == Config.SpeedValue then
            nextIdx = (i % #speeds) + 1
            break
        end
    end
    Config.SpeedValue = speeds[nextIdx]
    btn.Text = "Speed: " .. Config.SpeedValue
end)

-- Вкладка 3: MORPHS (включая поле для ввода UGC AssetId из каталога Roblox)
local MorphsPage = createTab("MORPHS", 3)
addCheckbox(MorphsPage, 1, 1, "Enable Morph", Config.MorphEnabled, function(v)
    Config.MorphEnabled = v
    if not v then
        clearMorphParts(LocalPlayer.Character)
    else
        AppliedMorphKey = ""
        Config.ThirdPerson = true
    end
end)

local morphButtons = {
    {col = 1, row = 2, name = "Rico", label = "Rico (Brawl)"},
    {col = 1, row = 3, name = "Shrek", label = "Shrek (Шрек)"},
    {col = 1, row = 4, name = "Madara", label = "Madara (Мадара)"},
    {col = 1, row = 5, name = "Gojo", label = "Gojo (Годжо)"},
    {col = 2, row = 1, name = "Sukuna", label = "Sukuna (Сукуна)"},
    {col = 2, row = 2, name = "Shadow", label = "Shadow (Сид)"},
    {col = 2, row = 3, name = "Ghost", label = "Ghost (CoD)"}
}

for _, m in ipairs(morphButtons) do
    addActionButton(MorphsPage, m.col, m.row, m.label, function()
        Config.MorphCharacter = m.name
        Config.MorphEnabled = true
        Config.ThirdPerson = true
        AppliedMorphKey = ""
    end)
end

local UgcInput = Instance.new("TextBox")
UgcInput.Size = UDim2.new(0.48, 0, 0, 24)
UgcInput.Position = UDim2.new(0.51, 0, 0, 3 * 26)
UgcInput.BackgroundColor3 = Color3.fromRGB(35, 12, 20)
UgcInput.BorderColor3 = Color3.fromRGB(145, 22, 50)
UgcInput.PlaceholderText = "UGC Asset ID..."
UgcInput.Text = ""
UgcInput.TextColor3 = Color3.fromRGB(255, 255, 255)
UgcInput.Font = Enum.Font.GothamBold
UgcInput.TextSize = 10
UgcInput.Parent = MorphsPage

addActionButton(MorphsPage, 2, 5, "Load UGC ID", function()
    local cleanId = string.match(UgcInput.Text, "%d+")
    if cleanId and LocalPlayer.Character then
        pcall(function()
            local objs = game:GetObjects("rbxassetid://" .. cleanId)
            for _, obj in ipairs(objs) do
                obj.Name = "AP_UGCAccessory"
                obj.Parent = LocalPlayer.Character
            end
            Config.ThirdPerson = true
        end)
    end
end)

-- Вкладка 4: VISUALS
local VisPage = createTab("VISUALS", 4)
addCheckbox(VisPage, 1, 1, "Enable ESP", Config.ESP, function(v) Config.ESP = v end)
addCheckbox(VisPage, 1, 2, "Enemies Only", Config.EnemiesOnly, function(v) Config.EnemiesOnly = v end)
addCheckbox(VisPage, 1, 3, "Chams (WH)", Config.Chams, function(v) Config.Chams = v end)
addCheckbox(VisPage, 1, 4, "2D Box", Config.Box2D, function(v) Config.Box2D = v end)
addCheckbox(VisPage, 1, 5, "Tracers", Config.Tracers, function(v) Config.Tracers = v end)
addCheckbox(VisPage, 2, 1, "Names", Config.NamesESP, function(v) Config.NamesESP = v end)
addCheckbox(VisPage, 2, 2, "Health HP", Config.HealthESP, function(v) Config.HealthESP = v end)

-- Вкладка 5: SKINS (Кнопка открытия окна Cosmetics Changer + пресеты + Нож + Перчи + Kill Effects)
local SkinsPage = createTab("SKINS", 5)

addActionButton(SkinsPage, 1, 1, "OPEN SKIN MENU", function()
    populateCosmeticsGrid(SearchBox.Text)
    CosmeticsWindow.Visible = not CosmeticsWindow.Visible
end)

addCheckbox(SkinsPage, 1, 2, "Butterfly Knife", Config.ButterflyKnife, function(v)
    Config.ButterflyKnife = v
    if not v and LocalPlayer.Character then
        local oldKnife = LocalPlayer.Character:FindFirstChild("AP_ButterflyKnife")
        if oldKnife then oldKnife:Destroy() end
    end
end)
addCheckbox(SkinsPage, 1, 3, "Gloves (Перчи)", Config.Gloves, function(v)
    Config.Gloves = v
    if not v and LocalPlayer.Character then
        for _, inst in ipairs(LocalPlayer.Character:GetChildren()) do
            if inst.Name == "AP_GlovePart" then inst:Destroy() end
        end
    end
end)
addCheckbox(SkinsPage, 1, 4, "Kill Effects", Config.KillEffect, function(v) Config.KillEffect = v end)

local skinList = {"Gold", "Ruby", "Purple", "Diamond", "Rainbow"}
for idx, skinName in ipairs(skinList) do
    addActionButton(SkinsPage, 2, idx, "Color: " .. skinName, function()
        Config.SelectedGameSkinModel = nil
        Config.SkinPreset = skinName
        Config.SkinEnabled = true
    end)
end

-- Вкладка 6: MISC (Unhook)
local MiscPage = createTab("MISC", 6)
local UnhookBtn = Instance.new("TextButton")
UnhookBtn.Size = UDim2.new(0.98, 0, 0, 32)
UnhookBtn.Position = UDim2.new(0, 0, 0, 10)
UnhookBtn.BackgroundColor3 = Color3.fromRGB(210, 25, 55)
UnhookBtn.Text = "UNHOOK (Выгрузить чит)"
UnhookBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
UnhookBtn.Font = Enum.Font.GothamBlack
UnhookBtn.TextSize = 12
UnhookBtn.Parent = MiscPage
local uc = Instance.new("UICorner")
uc.CornerRadius = UDim.new(0, 6)
uc.Parent = UnhookBtn

selectTab("SKINS")

-- 7. Морфы персонажей (включая Rico из Brawl Stars)
local function attachDecorPart(parentPart, size, offsetCF, color, material, shape, isNeonAura)
    if not parentPart or not parentPart:IsA("BasePart") then return nil end
    local p = Instance.new("Part")
    p.Name = "AP_MorphPart"
    p.Size = size
    p.Color = color
    p.Material = material or Enum.Material.SmoothPlastic
    p.Shape = shape or Enum.PartType.Block
    p.CanCollide = false
    p.Massless = true
    p.CastShadow = false
    p.CFrame = parentPart.CFrame * offsetCF
    p.Parent = parentPart

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = parentPart
    weld.Part1 = p
    weld.Parent = p

    if isNeonAura then
        local att = Instance.new("Attachment")
        att.Parent = p
        local pe = Instance.new("ParticleEmitter")
        pe.Color = ColorSequence.new(color)
        pe.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0)})
        pe.Lifetime = NumberRange.new(0.4, 0.7)
        pe.Speed = NumberRange.new(1.5, 4)
        pe.Rate = 18
        pe.Parent = att
    end
    return p
end

local function colorBodyParts(char, skinColor, torsoColor, legColor)
    for _, part in ipairs(char:GetChildren()) do
        if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
            local n = part.Name
            if n == "Head" or string.find(n, "Arm") or string.find(n, "Hand") then
                part.Color = skinColor
            elseif string.find(n, "Torso") then
                part.Color = torsoColor
            elseif string.find(n, "Leg") or string.find(n, "Foot") then
                part.Color = legColor
            end
        end
    end
end

local function applyCustomMorph(char)
    if not Config.MorphEnabled or not char then return end
    local head = char:FindFirstChild("Head")
    local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    local lowerTorso = char:FindFirstChild("LowerTorso") or torso
    if not head or not torso then return end

    local key = tostring(char) .. "_" .. Config.MorphCharacter
    if AppliedMorphKey == key and head:FindFirstChild("AP_MorphPart") then
        return
    end

    clearMorphParts(char)
    for _, acc in ipairs(char:GetChildren()) do
        if acc:IsA("Accessory") then
            local handle = acc:FindFirstChild("Handle")
            if handle and handle:IsA("BasePart") then
                handle.Transparency = 1
            end
        end
    end

    local preset = Config.MorphCharacter

    if preset == "Rico" then
        -- Робот Рико (Brawl Stars): сферический прозрачный купол-голова с циклопическим красным/голубым глазом, синий жилет и золотые шарики внутри торса
        colorBodyParts(char, Color3.fromRGB(165, 175, 190), Color3.fromRGB(35, 95, 220), Color3.fromRGB(45, 50, 62))
        local dome = attachDecorPart(head, Vector3.new(1.55, 1.55, 1.55), CFrame.new(0, 0.1, 0), Color3.fromRGB(200, 235, 255), Enum.Material.Glass, Enum.PartType.Ball)
        if dome then dome.Transparency = 0.35 end
        -- Большой светящийся глаз-объектив Рико
        attachDecorPart(head, Vector3.new(0.45, 0.45, 0.25), CFrame.new(0, 0.12, -0.68), Color3.fromRGB(255, 45, 75), Enum.Material.Neon, Enum.PartType.Ball)
        -- Синяя жилетка и жёлтые жвачки-шары внутри
        attachDecorPart(torso, Vector3.new(2.1, 1.4, 1.1), CFrame.new(0, 0.05, 0), Color3.fromRGB(30, 85, 210), Enum.Material.SmoothPlastic)
        attachDecorPart(torso, Vector3.new(0.35, 0.35, 0.35), CFrame.new(-0.3, 0.1, -0.45), Color3.fromRGB(255, 210, 35), Enum.Material.Neon, Enum.PartType.Ball)
        attachDecorPart(torso, Vector3.new(0.35, 0.35, 0.35), CFrame.new(0.3, -0.1, -0.45), Color3.fromRGB(65, 235, 120), Enum.Material.Neon, Enum.PartType.Ball)

    elseif preset == "Shrek" then
        colorBodyParts(char, Color3.fromRGB(115, 165, 55), Color3.fromRGB(225, 210, 175), Color3.fromRGB(85, 55, 35))
        attachDecorPart(head, Vector3.new(0.22, 0.55, 0.22), CFrame.new(-0.68, 0.35, 0) * CFrame.Angles(0, 0, math.rad(32)), Color3.fromRGB(115, 165, 55), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
        attachDecorPart(head, Vector3.new(0.22, 0.55, 0.22), CFrame.new(0.68, 0.35, 0) * CFrame.Angles(0, 0, math.rad(-32)), Color3.fromRGB(115, 165, 55), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
        attachDecorPart(torso, Vector3.new(2.08, 1.35, 1.08), CFrame.new(0, 0.05, 0), Color3.fromRGB(92, 58, 32), Enum.Material.Fabric)
        attachDecorPart(lowerTorso, Vector3.new(2.12, 0.32, 1.12), CFrame.new(0, 0.1, 0), Color3.fromRGB(45, 28, 18), Enum.Material.Leather)

    elseif preset == "Madara" then
        colorBodyParts(char, Color3.fromRGB(235, 200, 175), Color3.fromRGB(155, 22, 28), Color3.fromRGB(25, 25, 32))
        attachDecorPart(head, Vector3.new(1.45, 1.45, 1.45), CFrame.new(0, 0.15, 0.25), Color3.fromRGB(18, 18, 22), Enum.Material.SmoothPlastic)
        attachDecorPart(torso, Vector3.new(1.75, 1.7, 0.45), CFrame.new(0, 0.1, 0.65), Color3.fromRGB(18, 18, 22), Enum.Material.SmoothPlastic)
        attachDecorPart(head, Vector3.new(0.18, 0.12, 0.1), CFrame.new(-0.22, 0.12, -0.58), Color3.fromRGB(255, 20, 40), Enum.Material.Neon)
        attachDecorPart(head, Vector3.new(0.18, 0.12, 0.1), CFrame.new(0.22, 0.12, -0.58), Color3.fromRGB(255, 20, 40), Enum.Material.Neon)
        attachDecorPart(torso, Vector3.new(2.12, 1.45, 1.14), CFrame.new(0, 0.05, 0), Color3.fromRGB(150, 20, 26), Enum.Material.Metal)
        attachDecorPart(torso, Vector3.new(1.6, 1.8, 0.14), CFrame.new(0, 0.3, 0.85) * CFrame.Angles(0, 0, math.rad(15)), Color3.fromRGB(210, 185, 145), Enum.Material.Wood, Enum.PartType.Cylinder)

    elseif preset == "Gojo" then
        colorBodyParts(char, Color3.fromRGB(242, 215, 195), Color3.fromRGB(20, 22, 30), Color3.fromRGB(20, 22, 30))
        attachDecorPart(head, Vector3.new(1.38, 0.85, 1.38), CFrame.new(0, 0.52, 0.05), Color3.fromRGB(245, 248, 255), Enum.Material.SmoothPlastic)
        attachDecorPart(head, Vector3.new(1.26, 0.34, 1.26), CFrame.new(0, 0.12, -0.02), Color3.fromRGB(12, 12, 16), Enum.Material.Fabric)
        attachDecorPart(torso, Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 0, 0), Color3.fromRGB(55, 175, 255), Enum.Material.Neon, Enum.PartType.Ball, true)

    elseif preset == "Sukuna" then
        colorBodyParts(char, Color3.fromRGB(238, 205, 185), Color3.fromRGB(235, 232, 225), Color3.fromRGB(24, 24, 28))
        attachDecorPart(head, Vector3.new(1.35, 0.75, 1.35), CFrame.new(0, 0.48, 0.05), Color3.fromRGB(235, 125, 155), Enum.Material.SmoothPlastic)
        attachDecorPart(torso, Vector3.new(2.08, 1.4, 1.08), CFrame.new(0, 0.05, 0), Color3.fromRGB(235, 232, 225), Enum.Material.Fabric)
        attachDecorPart(lowerTorso, Vector3.new(2.12, 0.35, 1.12), CFrame.new(0, 0.1, 0), Color3.fromRGB(20, 20, 24), Enum.Material.Fabric)
        attachDecorPart(torso, Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 0, 0), Color3.fromRGB(220, 20, 45), Enum.Material.Neon, Enum.PartType.Ball, true)

    elseif preset == "Shadow" then
        colorBodyParts(char, Color3.fromRGB(230, 210, 195), Color3.fromRGB(16, 16, 22), Color3.fromRGB(16, 16, 22))
        attachDecorPart(head, Vector3.new(1.36, 1.32, 1.36), CFrame.new(0, 0.12, 0.08), Color3.fromRGB(18, 18, 24), Enum.Material.Fabric)
        attachDecorPart(torso, Vector3.new(2.2, 2.3, 0.25), CFrame.new(0, -0.35, 0.65) * CFrame.Angles(math.rad(12), 0, 0), Color3.fromRGB(18, 18, 24), Enum.Material.Fabric)
        attachDecorPart(torso, Vector3.new(2.24, 0.12, 0.28), CFrame.new(0, -1.45, 0.88) * CFrame.Angles(math.rad(12), 0, 0), Color3.fromRGB(165, 55, 255), Enum.Material.Neon, Enum.PartType.Block, true)

    elseif preset == "Ghost" then
        colorBodyParts(char, Color3.fromRGB(30, 32, 36), Color3.fromRGB(48, 52, 46), Color3.fromRGB(42, 45, 40))
        attachDecorPart(head, Vector3.new(1.26, 1.26, 1.26), CFrame.new(0, 0, 0), Color3.fromRGB(22, 24, 28), Enum.Material.Fabric)
        attachDecorPart(head, Vector3.new(0.85, 0.65, 0.12), CFrame.new(0, -0.22, -0.62), Color3.fromRGB(235, 235, 240), Enum.Material.SmoothPlastic)
        attachDecorPart(head, Vector3.new(0.95, 0.24, 0.14), CFrame.new(0, 0.14, -0.62), Color3.fromRGB(15, 15, 20), Enum.Material.Glass)
        attachDecorPart(torso, Vector3.new(2.1, 1.35, 1.15), CFrame.new(0, 0.05, 0), Color3.fromRGB(36, 38, 34), Enum.Material.Fabric)
    end

    AppliedMorphKey = key
end

-- 8. Мгновенная подписка на спавн/респавн моделей (фикс пропадания ВХ после конца спавн-защиты)
local function registerModel(model)
    if not model or not model:IsA("Model") or model == LocalPlayer.Character then return end
    if model:FindFirstChildOfClass("Humanoid") then
        TrackedHumanoids[model] = true
    end
end

local function fullScanHumanoids()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            TrackedHumanoids[plr.Character] = true
        end
    end
    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("Humanoid") and desc.Parent and desc.Parent:IsA("Model") and desc.Parent ~= LocalPlayer.Character then
            TrackedHumanoids[desc.Parent] = true
        end
    end
end

fullScanHumanoids()

Connections.DescAdded = Workspace.DescendantAdded:Connect(function(desc)
    if IsUnloaded then return end
    if desc:IsA("Humanoid") and desc.Parent and desc.Parent:IsA("Model") then
        registerModel(desc.Parent)
    end
end)

Connections.PlrAdded = Players.PlayerAdded:Connect(function(plr)
    if IsUnloaded then return end
    plr.CharacterAdded:Connect(function(char)
        task.wait(0.05)
        registerModel(char)
    end)
end)

for _, plr in ipairs(Players:GetPlayers()) do
    if plr ~= LocalPlayer then
        local c = plr.CharacterAdded:Connect(function(char)
            task.wait(0.05)
            registerModel(char)
        end)
        table.insert(Connections, c)
    end
end

-- 9. Проверка спавн-защиты (только реальный ForceField, чтобы игроки не пропадали после спавна)
local function hasSpawnProtection(model)
    if not Config.SpawnCheck then return false end
    if not model then return true end
    if model:FindFirstChildWhichIsA("ForceField", true) then
        return true
    end
    return false
end

-- 10. Определение команды
local function getTeamMarker(char)
    if not char then return nil end
    for _, inst in ipairs(char:GetChildren()) do
        if inst:IsA("Highlight") and inst.Name ~= "AP_Chams" then
            return tostring(inst.OutlineColor) .. "_" .. tostring(inst.FillColor)
        end
    end
    return nil
end

local function isTeammate(plr, targetChar)
    if not plr then return false end
    if plr == LocalPlayer then return true end

    local myChar = LocalPlayer.Character
    if LocalPlayer.Team ~= nil and plr.Team ~= nil then
        return plr.Team == LocalPlayer.Team
    end
    if not LocalPlayer.Neutral and not plr.Neutral and LocalPlayer.TeamColor == plr.TeamColor then
        return true
    end

    for _, key in ipairs({"Team", "TeamId", "Side", "Faction"}) do
        local a = LocalPlayer:GetAttribute(key) or (myChar and myChar:GetAttribute(key))
        local b = plr:GetAttribute(key) or (targetChar and targetChar:GetAttribute(key))
        if a ~= nil and b ~= nil and a == b then
            return true
        end
    end

    if myChar and targetChar then
        local m1 = getTeamMarker(myChar)
        local m2 = getTeamMarker(targetChar)
        if m1 and m2 and m1 == m2 then
            return true
        end
    end

    return false
end

-- 11. VisibleCheck
local VisRayParams = RaycastParams.new()
VisRayParams.FilterType = Enum.RaycastFilterType.Exclude
VisRayParams.IgnoreWater = true

local function isTargetVisible(targetPart, targetModel)
    if not Config.VisibleCheck then return true end
    local myChar = LocalPlayer.Character
    if not myChar then return false end

    local ignoreList = {myChar, targetModel, Camera}
    local origin = Camera.CFrame.Position
    local direction = targetPart.Position - origin

    for _ = 1, 5 do
        VisRayParams.FilterDescendantsInstances = ignoreList
        local result = Workspace:Raycast(origin, direction, VisRayParams)
        if not result then return true end
        local hitPart = result.Instance
        if hitPart.Transparency >= 0.75 or not hitPart.CanCollide then
            table.insert(ignoreList, hitPart)
        else
            return false
        end
    end
    return false
end

-- 12. Kill Effect
local function spawnKillEffect(position, color)
    if not Config.KillEffect then return end
    task.spawn(function()
        local sphere = Instance.new("Part")
        sphere.Name = "AP_KillWave"
        sphere.Shape = Enum.PartType.Ball
        sphere.Size = Vector3.new(1, 1, 1)
        sphere.Position = position
        sphere.Anchored = true
        sphere.CanCollide = false
        sphere.Material = Enum.Material.Neon
        sphere.Color = color
        sphere.Transparency = 0.15
        sphere.Parent = Workspace

        local att = Instance.new("Attachment")
        att.Parent = sphere
        local emitter = Instance.new("ParticleEmitter")
        emitter.Color = ColorSequence.new(color, Color3.fromRGB(255, 255, 255))
        emitter.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0)})
        emitter.Lifetime = NumberRange.new(0.45, 0.8)
        emitter.Speed = NumberRange.new(14, 28)
        emitter.SpreadAngle = Vector2.new(180, 180)
        emitter.Rate = 0
        emitter.Parent = att
        emitter:Emit(35)

        local tween = TweenService:Create(sphere, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = Vector3.new(14, 14, 14),
            Transparency = 1
        })
        tween:Play()
        task.wait(0.85)
        if sphere then sphere:Destroy() end
    end)
end

-- 13. Валидация модели
local function checkModel(model)
    if not model or not model.Parent or not model:IsA("Model") then return false end
    if model == LocalPlayer.Character then return false end

    local hum = model:FindFirstChildOfClass("Humanoid")
    local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
    local head = model:FindFirstChild("Head")
    local targetPart = model:FindFirstChild(Config.TargetPart) or head or root

    if not hum or not root or not targetPart then return false end

    local plr = Players:GetPlayerFromCharacter(model)
    local teammate = isTeammate(plr, model)

    if hum.Health <= 0 or hum:GetState() == Enum.HumanoidStateType.Dead then
        if not KilledDebounce[model] and not teammate then
            KilledDebounce[model] = true
            local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if myRoot and (root.Position - myRoot.Position).Magnitude < 250 then
                spawnKillEffect(root.Position, Color3.fromRGB(240, 35, 75))
            end
        end
        return false
    else
        KilledDebounce[model] = nil
    end

    local protected = hasSpawnProtection(model)
    return true, targetPart, head or root, root, hum, plr, teammate, protected
end

-- 14. Стабильный ESP (без пропадания при снятии ForceField)
local function removeEspEntry(model)
    local entry = EspCache[model]
    if not entry then return end
    if entry.hl then entry.hl:Destroy() end
    if entry.bb then entry.bb:Destroy() end
    if entry.box then pcall(function() entry.box:Remove() end) end
    if entry.tracer then pcall(function() entry.tracer:Remove() end) end
    EspCache[model] = nil
end

local function updateESP(validModels)
    for model, _ in pairs(EspCache) do
        if not validModels[model] or not Config.ESP then
            removeEspEntry(model)
        end
    end

    if not Config.ESP then return end
    local vp = Camera.ViewportSize
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local activeHighlights = 0

    for model, info in pairs(validModels) do
        if Config.EnemiesOnly and info.teammate then
            removeEspEntry(model)
        else
            local entry = EspCache[model]
            if not entry then
                entry = {}
                EspCache[model] = entry
            end

            local mainColor = info.teammate and Color3.fromRGB(45, 175, 255)
                or (info.protected and Color3.fromRGB(255, 210, 45) or Color3.fromRGB(240, 30, 70))

            local dist3D = myRoot and (info.root.Position - myRoot.Position).Magnitude or 0

            if Config.Chams and dist3D < 450 and activeHighlights < 28 then
                activeHighlights += 1
                if not entry.hl or not entry.hl.Parent or entry.hl.Adornee ~= model then
                    if entry.hl then entry.hl:Destroy() end
                    local hl = Instance.new("Highlight")
                    hl.Name = "AP_Chams"
                    hl.Adornee = model
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.FillTransparency = 0.55
                    hl.OutlineTransparency = 0.05
                    hl.Parent = CoreGui -- Родитель CoreGui, чтобы игра не удаляла Highlight при снятии спавн-защиты!
                    entry.hl = hl
                end
                entry.hl.FillColor = mainColor
                entry.hl.OutlineColor = Color3.fromRGB(255, 255, 255)
            elseif entry.hl then
                entry.hl:Destroy()
                entry.hl = nil
            end

            if Config.NamesESP or Config.HealthESP then
                if not entry.bb or not entry.bb.Parent then
                    local bb = Instance.new("BillboardGui")
                    bb.Name = "AP_Tag"
                    bb.Size = UDim2.new(0, 140, 0, 32)
                    bb.StudsOffset = Vector3.new(0, 2.7, 0)
                    bb.AlwaysOnTop = true
                    bb.Adornee = info.head
                    bb.Parent = CoreGui

                    local txt = Instance.new("TextLabel")
                    txt.Name = "Label"
                    txt.Size = UDim2.new(1, 0, 1, 0)
                    txt.BackgroundTransparency = 1
                    txt.TextColor3 = Color3.fromRGB(255, 255, 255)
                    txt.TextStrokeTransparency = 0.3
                    txt.Font = Enum.Font.GothamBold
                    txt.TextSize = 11
                    txt.Parent = bb
                    entry.bb = bb
                end
                entry.bb.Adornee = info.head
                local label = entry.bb:FindFirstChild("Label")
                if label then
                    local n = Config.NamesESP and (info.plr and info.plr.Name or model.Name) or ""
                    local h = Config.HealthESP and (" [" .. math.floor(info.hum.Health) .. "]") or ""
                    local s = info.protected and " [SHIELD]" or ""
                    label.Text = n .. h .. s
                end
            elseif entry.bb then
                entry.bb:Destroy()
                entry.bb = nil
            end

            if hasDrawing and (Config.Box2D or Config.Tracers) then
                local rootPos, onScreen = Camera:WorldToViewportPoint(info.root.Position)
                if onScreen and rootPos.Z > 0 then
                    local headPos = Camera:WorldToViewportPoint(info.head.Position + Vector3.new(0, 0.6, 0))
                    local footPos = Camera:WorldToViewportPoint(info.root.Position - Vector3.new(0, 3.0, 0))
                    local h = math.abs(footPos.Y - headPos.Y)
                    local w = h * 0.55

                    if Config.Box2D then
                        if not entry.box then
                            entry.box = Drawing.new("Square")
                            entry.box.Thickness = 1.4
                            entry.box.Filled = false
                        end
                        entry.box.Size = Vector2.new(w, h)
                        entry.box.Position = Vector2.new(rootPos.X - w / 2, headPos.Y)
                        entry.box.Color = mainColor
                        entry.box.Visible = true
                    elseif entry.box then
                        entry.box.Visible = false
                    end

                    if Config.Tracers then
                        if not entry.tracer then
                            entry.tracer = Drawing.new("Line")
                            entry.tracer.Thickness = 1.2
                        end
                        entry.tracer.From = Vector2.new(vp.X / 2, vp.Y)
                        entry.tracer.To = Vector2.new(rootPos.X, footPos.Y)
                        entry.tracer.Color = mainColor
                        entry.tracer.Visible = true
                    elseif entry.tracer then
                        entry.tracer.Visible = false
                    end
                else
                    if entry.box then entry.box.Visible = false end
                    if entry.tracer then entry.tracer.Visible = false end
                end
            else
                if entry.box then entry.box.Visible = false end
                if entry.tracer then entry.tracer.Visible = false end
            end
        end
    end
end

-- 15. Выбор цели
local function getBestTarget(validModels, useFovLimit, customRadius)
    local vp = Camera.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")

    local bestPart = nil
    local bestScore = math.huge

    for model, info in pairs(validModels) do
        local skipTeam = Config.TeamCheck and info.teammate
        local skipSpawn = Config.SpawnCheck and info.protected

        if not skipTeam and not skipSpawn then
            local part = info.targetPart
            if not useFovLimit then
                local dist3D = myRoot and (part.Position - myRoot.Position).Magnitude or 0
                if dist3D < bestScore and isTargetVisible(part, model) then
                    bestScore = dist3D
                    bestPart = part
                end
            else
                local pos, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen and pos.Z > 0 then
                    local screenDist = (Vector2.new(pos.X, pos.Y) - center).Magnitude
                    local lim = customRadius or Config.FOVRadius
                    if screenDist <= lim and screenDist < bestScore and isTargetVisible(part, model) then
                        bestScore = screenDist
                        bestPart = part
                    end
                end
            end
        end
    end

    return bestPart
end

-- 16. SkinChanger: подмена 3D-модели оружия из Cosmetics Changer + цветовые темы
local function getSkinStyle(preset)
    if preset == "Gold" then
        return Color3.fromRGB(255, 200, 45), Enum.Material.Foil
    elseif preset == "Ruby" then
        return Color3.fromRGB(235, 20, 60), Enum.Material.Neon
    elseif preset == "Purple" then
        return Color3.fromRGB(165, 55, 255), Enum.Material.Neon
    elseif preset == "Diamond" then
        return Color3.fromRGB(95, 235, 255), Enum.Material.ForceField
    elseif preset == "Rainbow" then
        local hue = (tick() * 0.35) % 1
        return Color3.fromHSV(hue, 0.9, 1), Enum.Material.Neon
    end
    return Color3.fromRGB(235, 20, 60), Enum.Material.Neon
end

local function applySelectedGameSkin(myChar)
    if not Config.SelectedGameSkinModel or not myChar then return end
    local tool = myChar:FindFirstChildOfClass("Tool")
    if not tool then return end
    local handle = tool:FindFirstChild("Handle")
    if not handle or not handle:IsA("BasePart") then return end

    if tool:FindFirstChild("AP_CustomWeaponSkin") then return end

    -- Скрываем оригинальные меши пистолета и привариваем выбранный скин из игры
    for _, d in ipairs(tool:GetDescendants()) do
        if d:IsA("BasePart") then
            d.Transparency = 1
        end
    end

    local skinClone = Config.SelectedGameSkinModel:Clone()
    skinClone.Name = "AP_CustomWeaponSkin"
    skinClone.Parent = tool

    local primary = skinClone:FindFirstChild("Handle") or skinClone:FindFirstChildWhichIsA("BasePart", true)
    if primary then
        for _, p in ipairs(skinClone:GetDescendants()) do
            if p:IsA("BasePart") then
                p.CanCollide = false
                p.Massless = true
                local relCF = primary.CFrame:ToObjectSpace(p.CFrame)
                p.CFrame = handle.CFrame * relCF
                local w = Instance.new("WeldConstraint")
                w.Part0 = handle
                w.Part1 = p
                w.Parent = p
            end
        end
    end
end

local function paintWeaponModel(container, color, material)
    if not container then return end
    for _, inst in ipairs(container:GetDescendants()) do
        if inst:IsA("BasePart") and inst.Name ~= "AP_MorphPart" then
            local n = string.lower(inst.Name)
            if not string.find(n, "arm") and not string.find(n, "hand") and not string.find(n, "torso") then
                inst.Color = color
                inst.Material = material
                if inst:IsA("MeshPart") then
                    inst.TextureID = ""
                end
                local sm = inst:FindFirstChildOfClass("SpecialMesh")
                if sm then
                    sm.TextureId = ""
                end
            end
        end
    end
end

local function updateSkinChanger()
    local color, material = getSkinStyle(Config.SkinPreset)
    local myChar = LocalPlayer.Character

    if Config.SkinEnabled then
        if Config.SelectedGameSkinModel then
            applySelectedGameSkin(myChar)
        elseif myChar then
            local tool = myChar:FindFirstChildOfClass("Tool")
            if tool then
                paintWeaponModel(tool, color, material)
            end
        end
    end
end

-- 17. TriggerBot
local lastShot = 0
local TrigRayParams = RaycastParams.new()
TrigRayParams.FilterType = Enum.RaycastFilterType.Exclude
TrigRayParams.IgnoreWater = true

local function updateTriggerBot()
    if not Config.TriggerBot then return end
    local now = tick()
    if now - lastShot < Config.TriggerDelay then return end

    local myChar = LocalPlayer.Character
    if not myChar then return end
    local tool = myChar:FindFirstChildOfClass("Tool")
    if not tool then return end

    local vp = Camera.ViewportSize
    local ray = Camera:ViewportPointToRay(vp.X / 2, vp.Y / 2)
    TrigRayParams.FilterDescendantsInstances = {myChar, Camera}

    local hit = Workspace:Raycast(ray.Origin, ray.Direction * 500, TrigRayParams)
    if hit and hit.Instance then
        local model = hit.Instance:FindFirstAncestorOfClass("Model")
        if model then
            local ok, _, _, _, _, _, teammate, protected = checkModel(model)
            if ok and not (Config.TeamCheck and teammate) and not (Config.SpawnCheck and protected) then
                lastShot = now
                tool:Activate()
            end
        end
    end
end

-- 18. Физика HVH
Connections.Physics = RunService.Heartbeat:Connect(function(dt)
    if IsUnloaded then return end

    local myChar = LocalPlayer.Character
    if not myChar then return end

    local hum = myChar:FindFirstChildOfClass("Humanoid")
    local root = myChar:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return end

    if Config.Spinbot then
        hum.AutoRotate = false
        SpinAngle = (SpinAngle + Config.SpinSpeed * dt * 15) % 360
        local pos = root.Position
        root.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(SpinAngle), 0)
    end

    if Config.SpeedHack and hum.MoveDirection.Magnitude > 0 then
        local extraSpeed = math.max(0, Config.SpeedValue - 16)
        root.CFrame = root.CFrame + (hum.MoveDirection * extraSpeed * dt)
    end

    if Config.Bhop and hum.MoveDirection.Magnitude > 0 then
        if hum.FloorMaterial ~= Enum.Material.Air then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end

    if Config.RapidFire then
        local tool = myChar:FindFirstChildOfClass("Tool")
        if tool and tool.Enabled then
            tool:Activate()
        end
    end

    if Config.Aimbot and Config.AimMode == "Rage" and SilentTargetPart and SilentTargetPart.Parent and Camera then
        local curCF = Camera.CFrame
        Camera.CFrame = CFrame.lookAt(curCF.Position, SilentTargetPart.Position)
    end
end)

-- 19. Главный цикл рендера
Connections.Render = RunService.RenderStepped:Connect(function()
    if IsUnloaded then return end
    Camera = Workspace.CurrentCamera
    if not Camera then return end

    local myChar = LocalPlayer.Character
    if myChar then
        applyCustomMorph(myChar)
    end

    if FovCircle then
        local vp = Camera.ViewportSize
        FovCircle.Position = Vector2.new(vp.X / 2, vp.Y / 2)
        FovCircle.Radius = Config.FOVRadius
        FovCircle.Visible = Config.ShowFOV and (Config.Aimbot or Config.SilentAim)
    end

    -- Очищаем уничтоженные модели из TrackedHumanoids
    for model, _ in pairs(TrackedHumanoids) do
        if not model or not model.Parent then
            TrackedHumanoids[model] = nil
        end
    end

    local validModels = {}
    for model, _ in pairs(TrackedHumanoids) do
        local ok, targetPart, head, root, hum, plr, teammate, protected = checkModel(model)
        if ok then
            validModels[model] = {
                targetPart = targetPart,
                head = head,
                root = root,
                hum = hum,
                plr = plr,
                teammate = teammate,
                protected = protected
            }
        end
    end

    updateESP(validModels)
    updateSkinChanger()

    local rageTarget = getBestTarget(validModels, false)
    local fovTarget = getBestTarget(validModels, true, Config.FOVRadius)
    SilentTargetPart = (Config.AimMode == "Rage") and (rageTarget or fovTarget) or fovTarget

    if Config.Aimbot then
        local chosen = (Config.AimMode == "Rage") and rageTarget or fovTarget
        if chosen then
            local curCF = Camera.CFrame
            local targetCF = CFrame.lookAt(curCF.Position, chosen.Position)
            if Config.AimMode == "Rage" then
                Camera.CFrame = targetCF
            else
                Camera.CFrame = curCF:Lerp(targetCF, Config.LegitSmooth)
            end
        end
    end

    updateTriggerBot()
end)

-- 20. Приоритет Last: принудительное скрытие рук от 1-го лица после всех скриптов игры
RunService:BindToRenderStep("AP_ThirdPersonFix", Enum.RenderPriority.Last.Value + 5, function()
    if IsUnloaded or not Config.ThirdPerson then return end
    Camera = Workspace.CurrentCamera
    if not Camera then return end

    LocalPlayer.CameraMode = Enum.CameraMode.Classic
    LocalPlayer.CameraMinZoomDistance = Config.ThirdPersonDist
    LocalPlayer.CameraMaxZoomDistance = Config.ThirdPersonDist

    -- 1) Скрываем все ViewModel-руки в Camera
    for _, obj in ipairs(Camera:GetDescendants()) do
        if obj:IsA("BasePart") then
            obj.LocalTransparencyModifier = 1
        end
    end

    -- 2) Скрываем клонированные ViewModel-модели рук в Workspace (если игра спавнит их туда)
    for _, child in ipairs(Workspace:GetChildren()) do
        if child:IsA("Model") and child ~= LocalPlayer.Character then
            local n = string.lower(child.Name)
            if string.find(n, "viewmodel") or string.find(n, "arms") or string.find(n, "firstperson") or string.find(n, "fp_") then
                for _, p in ipairs(child:GetDescendants()) do
                    if p:IsA("BasePart") then
                        p.LocalTransparencyModifier = 1
                    end
                end
            end
        end
    end

    -- 3) Делаем видимым нашего персонажа в 3-м лице
    local myChar = LocalPlayer.Character
    if myChar then
        for _, part in ipairs(myChar:GetDescendants()) do
            if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                if not (part.Parent and part.Parent:IsA("Accessory") and Config.MorphEnabled) then
                    part.LocalTransparencyModifier = 0
                end
            end
        end
    end
end)

-- 21. Полный Unhook
local function fullUnhook()
    if IsUnloaded then return end
    IsUnloaded = true
    SilentTargetPart = nil

    pcall(function()
        RunService:UnbindFromRenderStep("AP_ThirdPersonFix")
    end)

    for _, conn in pairs(Connections) do
        if conn then conn:Disconnect() end
    end
    table.clear(Connections)

    LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
    LocalPlayer.CameraMinZoomDistance = 0.5
    LocalPlayer.CameraMaxZoomDistance = 0.5

    if Camera then
        for _, obj in ipairs(Camera:GetDescendants()) do
            if obj:IsA("BasePart") then
                obj.LocalTransparencyModifier = 0
            end
        end
    end

    local myChar = LocalPlayer.Character
    if myChar then
        local hum = myChar:FindFirstChildOfClass("Humanoid")
        if hum then hum.AutoRotate = true end
        clearMorphParts(myChar)
        for _, acc in ipairs(myChar:GetChildren()) do
            if acc:IsA("Accessory") and acc:FindFirstChild("Handle") then
                acc.Handle.Transparency = 0
            end
        end
    end

    if FovCircle then
        pcall(function() FovCircle:Remove() end)
        FovCircle = nil
    end

    for model, _ in pairs(EspCache) do
        removeEspEntry(model)
    end
    table.clear(EspCache)

    if ScreenGui then
        ScreenGui:Destroy()
        ScreenGui = nil
    end
end

UnhookBtn.MouseButton1Click:Connect(fullUnhook)

