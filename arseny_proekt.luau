-- ArsenyProekt v8 | Deagle Arena (Mobile Delta Executor)
-- Features: Fixed 3rd Person (hides 1st-person ViewModel arms), Custom Character Morphs (Shrek, Madara, Gojo, Sukuna, Shadow, Ghost, V1),
-- Spinbot, Rage/Legit + Silent Aim, SkinHack (Deagle + Butterfly + Gloves + Kill Effects), SpawnCheck, TeamCheck, Unhook

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Config = {
    -- AIM
    Aimbot = true,
    AimMode = "Rage", -- "Legit" или "Rage"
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

    -- MORPHS (Кастомные модельки)
    MorphEnabled = false,
    MorphCharacter = "Shrek", -- "Shrek", "Madara", "Gojo", "Sukuna", "Shadow", "Ghost", "V1"

    -- VISUALS
    ESP = true,
    EnemiesOnly = true,
    Chams = true,
    Box2D = true,
    Tracers = false,
    NamesESP = true,
    HealthESP = true,

    -- SKINS
    SkinEnabled = true,
    SkinPreset = "Ruby", -- "Gold", "Ruby", "Purple", "Diamond", "Rainbow"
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

-- 1. Очистка старых копий
local GUI_NAME = "ArsenyProekt_V8"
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

-- 4. UI (Touch-Safe, темно-бордовый стиль + вкладка MORPHS)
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
MainFrame.Position = UDim2.new(0.5, -207, 0.12, 0)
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
BrandLabel.Text = "ArsenyProekt v8"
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

-- Очистка морфа при выключении
local function clearMorphParts(char)
    if not char then return end
    for _, inst in ipairs(char:GetDescendants()) do
        if inst.Name == "AP_MorphPart" or inst.Name == "AP_MorphShirt" or inst.Name == "AP_MorphPants" then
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

-- Вкладка 3: MORPHS (Шрек, Мадара, Годжо, Сукуна, Шадоу, Гоуст, V1)
local MorphsPage = createTab("MORPHS", 3)
addCheckbox(MorphsPage, 1, 1, "Enable Morph", Config.MorphEnabled, function(v)
    Config.MorphEnabled = v
    if not v then
        clearMorphParts(LocalPlayer.Character)
    else
        AppliedMorphKey = ""
        if not Config.ThirdPerson then
            Config.ThirdPerson = true
        end
    end
end)

local morphButtons = {
    {col = 1, row = 2, name = "Shrek", label = "Shrek (Шрек)"},
    {col = 1, row = 3, name = "Madara", label = "Madara (Мадара)"},
    {col = 1, row = 4, name = "Gojo", label = "Gojo (Годжо)"},
    {col = 1, row = 5, name = "Sukuna", label = "Sukuna (Сукуна)"},
    {col = 2, row = 1, name = "Shadow", label = "Shadow (Сид)"},
    {col = 2, row = 2, name = "Ghost", label = "Ghost (CoD)"},
    {col = 2, row = 3, name = "V1", label = "V1 (Ultrakill)"}
}

for _, m in ipairs(morphButtons) do
    addActionButton(MorphsPage, m.col, m.row, m.label, function()
        Config.MorphCharacter = m.name
        Config.MorphEnabled = true
        Config.ThirdPerson = true -- Автоматически включает 3-е лицо, чтобы сразу видеть модельку
        AppliedMorphKey = ""
    end)
end

-- Вкладка 4: VISUALS
local VisPage = createTab("VISUALS", 4)
addCheckbox(VisPage, 1, 1, "Enable ESP", Config.ESP, function(v) Config.ESP = v end)
addCheckbox(VisPage, 1, 2, "Enemies Only", Config.EnemiesOnly, function(v) Config.EnemiesOnly = v end)
addCheckbox(VisPage, 1, 3, "Chams (WH)", Config.Chams, function(v) Config.Chams = v end)
addCheckbox(VisPage, 1, 4, "2D Box", Config.Box2D, function(v) Config.Box2D = v end)
addCheckbox(VisPage, 1, 5, "Tracers", Config.Tracers, function(v) Config.Tracers = v end)
addCheckbox(VisPage, 2, 1, "Names", Config.NamesESP, function(v) Config.NamesESP = v end)
addCheckbox(VisPage, 2, 2, "Health HP", Config.HealthESP, function(v) Config.HealthESP = v end)

-- Вкладка 5: SKINS
local SkinsPage = createTab("SKINS", 5)
addCheckbox(SkinsPage, 1, 1, "Deagle Skins", Config.SkinEnabled, function(v) Config.SkinEnabled = v end)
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
    addActionButton(SkinsPage, 2, idx, "Theme: " .. skinName, function()
        Config.SkinPreset = skinName
        Config.SkinEnabled = true
    end)
end

-- Вкладка 6: MISC (Unhook)
local MiscPage = createTab("MISC", 6)

local InfoLbl = Instance.new("TextLabel")
InfoLbl.Size = UDim2.new(1, 0, 0, 40)
InfoLbl.BackgroundTransparency = 1
InfoLbl.Text = "ArsenyProekt v8 | Deagle Arena\nНажми кнопку ниже для полной выгрузки:"
InfoLbl.TextColor3 = Color3.fromRGB(210, 210, 220)
InfoLbl.Font = Enum.Font.GothamSemibold
InfoLbl.TextSize = 11
InfoLbl.TextXAlignment = Enum.TextXAlignment.Left
InfoLbl.Parent = MiscPage

local UnhookBtn = Instance.new("TextButton")
UnhookBtn.Size = UDim2.new(0.98, 0, 0, 32)
UnhookBtn.Position = UDim2.new(0, 0, 0, 46)
UnhookBtn.BackgroundColor3 = Color3.fromRGB(210, 25, 55)
UnhookBtn.Text = "UNHOOK (Выгрузить чит)"
UnhookBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
UnhookBtn.Font = Enum.Font.GothamBlack
UnhookBtn.TextSize = 12
UnhookBtn.Parent = MiscPage
local uc = Instance.new("UICorner")
uc.CornerRadius = UDim.new(0, 6)
uc.Parent = UnhookBtn

selectTab("MORPHS")

-- 5. Построение 3D-моделей персонажей (Шрек, Мадара, Годжо, Сукуна, Шадоу, Гоуст, V1)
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
    -- Скрываем стандартные шапки/волосы, чтобы не торчали сквозь морф
    for _, acc in ipairs(char:GetChildren()) do
        if acc:IsA("Accessory") then
            local handle = acc:FindFirstChild("Handle")
            if handle and handle:IsA("BasePart") then
                handle.Transparency = 1
            end
        end
    end

    local preset = Config.MorphCharacter

    if preset == "Shrek" then
        -- Зеленый огр, рожки-уши на голове, бежевая жилетка, коричневый пояс и штаны
        colorBodyParts(char, Color3.fromRGB(115, 165, 55), Color3.fromRGB(225, 210, 175), Color3.fromRGB(85, 55, 35))
        -- Уши-трубочки Шрека
        attachDecorPart(head, Vector3.new(0.22, 0.55, 0.22), CFrame.new(-0.68, 0.35, 0) * CFrame.Angles(0, 0, math.rad(32)), Color3.fromRGB(115, 165, 55), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
        attachDecorPart(head, Vector3.new(0.22, 0.55, 0.22), CFrame.new(0.68, 0.35, 0) * CFrame.Angles(0, 0, math.rad(-32)), Color3.fromRGB(115, 165, 55), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
        -- Коричневый жилет и пояс
        attachDecorPart(torso, Vector3.new(2.08, 1.35, 1.08), CFrame.new(0, 0.05, 0), Color3.fromRGB(92, 58, 32), Enum.Material.Fabric)
        attachDecorPart(lowerTorso, Vector3.new(2.12, 0.32, 1.12), CFrame.new(0, 0.1, 0), Color3.fromRGB(45, 28, 18), Enum.Material.Leather)

    elseif preset == "Madara" then
        -- Красная броня Учихи, длинные черные волосы, светящиеся глаза Шаринган, веер Гунбай за спиной
        colorBodyParts(char, Color3.fromRGB(235, 200, 175), Color3.fromRGB(155, 22, 28), Color3.fromRGB(25, 25, 32))
        -- Пышные черные волосы
        attachDecorPart(head, Vector3.new(1.45, 1.45, 1.45), CFrame.new(0, 0.15, 0.25), Color3.fromRGB(18, 18, 22), Enum.Material.SmoothPlastic)
        attachDecorPart(torso, Vector3.new(1.75, 1.7, 0.45), CFrame.new(0, 0.1, 0.65), Color3.fromRGB(18, 18, 22), Enum.Material.SmoothPlastic)
        -- Светящиеся красные глаза
        attachDecorPart(head, Vector3.new(0.18, 0.12, 0.1), CFrame.new(-0.22, 0.12, -0.58), Color3.fromRGB(255, 20, 40), Enum.Material.Neon)
        attachDecorPart(head, Vector3.new(0.18, 0.12, 0.1), CFrame.new(0.22, 0.12, -0.58), Color3.fromRGB(255, 20, 40), Enum.Material.Neon)
        -- Броня и наплечники
        attachDecorPart(torso, Vector3.new(2.12, 1.45, 1.14), CFrame.new(0, 0.05, 0), Color3.fromRGB(150, 20, 26), Enum.Material.Metal)
        -- Веер Гунбай за спиной
        attachDecorPart(torso, Vector3.new(1.6, 1.8, 0.14), CFrame.new(0, 0.3, 0.85) * CFrame.Angles(0, 0, math.rad(15)), Color3.fromRGB(210, 185, 145), Enum.Material.Wood, Enum.PartType.Cylinder)

    elseif preset == "Gojo" then
        -- Черная форма, черная повязка на глазах, белые волосы и неоново-синяя аура
        colorBodyParts(char, Color3.fromRGB(242, 215, 195), Color3.fromRGB(20, 22, 30), Color3.fromRGB(20, 22, 30))
        -- Белые волосы
        attachDecorPart(head, Vector3.new(1.38, 0.85, 1.38), CFrame.new(0, 0.52, 0.05), Color3.fromRGB(245, 248, 255), Enum.Material.SmoothPlastic)
        -- Черная повязка на глаза
        attachDecorPart(head, Vector3.new(1.26, 0.34, 1.26), CFrame.new(0, 0.12, -0.02), Color3.fromRGB(12, 12, 16), Enum.Material.Fabric)
        -- Аура Бесконечности
        attachDecorPart(torso, Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 0, 0), Color3.fromRGB(55, 175, 255), Enum.Material.Neon, Enum.PartType.Ball, true)

    elseif preset == "Sukuna" then
        -- Светлое кимоно, розовые волосы, метки проклятия, темно-красная аура
        colorBodyParts(char, Color3.fromRGB(238, 205, 185), Color3.fromRGB(235, 232, 225), Color3.fromRGB(24, 24, 28))
        attachDecorPart(head, Vector3.new(1.35, 0.75, 1.35), CFrame.new(0, 0.48, 0.05), Color3.fromRGB(235, 125, 155), Enum.Material.SmoothPlastic)
        attachDecorPart(torso, Vector3.new(2.08, 1.4, 1.08), CFrame.new(0, 0.05, 0), Color3.fromRGB(235, 232, 225), Enum.Material.Fabric)
        attachDecorPart(lowerTorso, Vector3.new(2.12, 0.35, 1.12), CFrame.new(0, 0.1, 0), Color3.fromRGB(20, 20, 24), Enum.Material.Fabric)
        attachDecorPart(torso, Vector3.new(0.4, 0.4, 0.4), CFrame.new(0, 0, 0), Color3.fromRGB(220, 20, 45), Enum.Material.Neon, Enum.PartType.Ball, true)

    elseif preset == "Shadow" then
        -- Черный плащ с фиолетовой неоновой окантовкой, капюшон и фиолетовая аура
        colorBodyParts(char, Color3.fromRGB(230, 210, 195), Color3.fromRGB(16, 16, 22), Color3.fromRGB(16, 16, 22))
        attachDecorPart(head, Vector3.new(1.36, 1.32, 1.36), CFrame.new(0, 0.12, 0.08), Color3.fromRGB(18, 18, 24), Enum.Material.Fabric)
        attachDecorPart(torso, Vector3.new(2.2, 2.3, 0.25), CFrame.new(0, -0.35, 0.65) * CFrame.Angles(math.rad(12), 0, 0), Color3.fromRGB(18, 18, 24), Enum.Material.Fabric)
        attachDecorPart(torso, Vector3.new(2.24, 0.12, 0.28), CFrame.new(0, -1.45, 0.88) * CFrame.Angles(math.rad(12), 0, 0), Color3.fromRGB(165, 55, 255), Enum.Material.Neon, Enum.PartType.Block, true)

    elseif preset == "Ghost" then
        -- Тактическая форма, балаклава с белым черепом и темные очки
        colorBodyParts(char, Color3.fromRGB(30, 32, 36), Color3.fromRGB(48, 52, 46), Color3.fromRGB(42, 45, 40))
        attachDecorPart(head, Vector3.new(1.26, 1.26, 1.26), CFrame.new(0, 0, 0), Color3.fromRGB(22, 24, 28), Enum.Material.Fabric)
        -- Белая маска-череп спереди
        attachDecorPart(head, Vector3.new(0.85, 0.65, 0.12), CFrame.new(0, -0.22, -0.62), Color3.fromRGB(235, 235, 240), Enum.Material.SmoothPlastic)
        -- Темные очки
        attachDecorPart(head, Vector3.new(0.95, 0.24, 0.14), CFrame.new(0, 0.14, -0.62), Color3.fromRGB(15, 15, 20), Enum.Material.Glass)
        -- Тактический бронежилет
        attachDecorPart(torso, Vector3.new(2.1, 1.35, 1.15), CFrame.new(0, 0.05, 0), Color3.fromRGB(36, 38, 34), Enum.Material.Fabric)

    elseif preset == "V1" then
        -- Синий робот Ultrakill, светящийся желтый глаз-визор и золотые крылья
        colorBodyParts(char, Color3.fromRGB(32, 95, 215), Color3.fromRGB(32, 95, 215), Color3.fromRGB(28, 32, 42))
        attachDecorPart(head, Vector3.new(1.22, 1.15, 1.35), CFrame.new(0, 0.05, -0.05), Color3.fromRGB(32, 95, 215), Enum.Material.Metal)
        attachDecorPart(head, Vector3.new(0.55, 0.45, 0.15), CFrame.new(0, 0.05, -0.68), Color3.fromRGB(255, 215, 30), Enum.Material.Neon)
        -- Золотые крылья за спиной
        for i = -1, 1, 2 do
            attachDecorPart(torso, Vector3.new(0.12, 1.85, 0.35), CFrame.new(i * 0.95, 0.45, 0.75) * CFrame.Angles(0, 0, math.rad(i * -28)), Color3.fromRGB(255, 195, 35), Enum.Material.Neon)
            attachDecorPart(torso, Vector3.new(0.12, 1.55, 0.3), CFrame.new(i * 1.15, -0.05, 0.78) * CFrame.Angles(0, 0, math.rad(i * -48)), Color3.fromRGB(255, 195, 35), Enum.Material.Neon)
        end
    end

    AppliedMorphKey = key
end

-- 6. Фикс рук от 1-го лица при включенном 3rd Person
local function syncThirdPersonVisibility(myChar)
    if Config.ThirdPerson then
        LocalPlayer.CameraMode = Enum.CameraMode.Classic
        LocalPlayer.CameraMinZoomDistance = Config.ThirdPersonDist
        LocalPlayer.CameraMaxZoomDistance = Config.ThirdPersonDist

        -- Скрываем ViewModel-руки от 1-го лица внутри Camera
        if Camera then
            for _, obj in ipairs(Camera:GetDescendants()) do
                if obj:IsA("BasePart") then
                    obj.LocalTransparencyModifier = 1
                end
            end
        end

        -- Делаем видимыми все части своего персонажа в 3-м лице (включая морф)
        if myChar then
            for _, part in ipairs(myChar:GetDescendants()) do
                if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                    if not (part.Parent and part.Parent:IsA("Accessory") and Config.MorphEnabled) then
                        part.LocalTransparencyModifier = 0
                    end
                end
            end
        end
    end
end

-- 7. Проверка спавн-защиты
local function hasSpawnProtection(model)
    if not Config.SpawnCheck then return false end
    if not model then return true end

    if model:FindFirstChildWhichIsA("ForceField", true) then
        return true
    end

    for _, attr in ipairs({"Invulnerable", "SpawnProtection", "God", "Protected", "Safe"}) do
        if model:GetAttribute(attr) == true then
            return true
        end
    end

    local head = model:FindFirstChild("Head")
    local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
    if (head and head:IsA("BasePart") and head.Transparency >= 0.15)
        or (torso and torso:IsA("BasePart") and torso.Transparency >= 0.15) then
        return true
    end

    return false
end

-- 8. Определение команды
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

-- 9. VisibleCheck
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

-- 10. Эффект убийства (Kill Effect)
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

-- 11. Кэширование Humanoid-моделей
local function rebuildHumanoidList()
    local list = {}
    local seen = {}

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            list[plr.Character] = true
            seen[plr.Character] = true
        end
    end

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("Humanoid") then
            local model = desc.Parent
            if model and model:IsA("Model") and model ~= LocalPlayer.Character and not seen[model] then
                list[model] = true
                seen[model] = true
            end
        end
    end

    TrackedHumanoids = list
end

rebuildHumanoidList()
task.spawn(function()
    while not IsUnloaded do
        task.wait(0.35)
        if not IsUnloaded then
            pcall(rebuildHumanoidList)
        end
    end
end)

-- 12. Валидация модели
local function checkModel(model)
    if not model or not model.Parent or not model:IsA("Model") then return false end
    if model == LocalPlayer.Character then return false end

    local hum = model:FindFirstChildOfClass("Humanoid")
    local root = model:FindFirstChild("HumanoidRootPart")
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

-- 13. Обновление ESP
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

            if Config.Chams and dist3D < 420 and activeHighlights < 26 then
                activeHighlights += 1
                if not entry.hl or not entry.hl.Parent then
                    local hl = Instance.new("Highlight")
                    hl.Name = "AP_Chams"
                    hl.Adornee = model
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.FillTransparency = 0.58
                    hl.OutlineTransparency = 0.05
                    hl.Parent = model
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
                    bb.Parent = model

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

-- 14. Выбор цели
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

-- 15. SkinHack: Deagle + Butterfly + Gloves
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

local function updateButterflyAndGloves(myChar, color, material)
    if not myChar then return end

    if Config.Gloves then
        local limbNames = {"LeftHand", "RightHand", "LeftLowerArm", "RightLowerArm", "Left Arm", "Right Arm"}
        for _, limbName in ipairs(limbNames) do
            local limb = myChar:FindFirstChild(limbName)
            if limb and limb:IsA("BasePart") then
                local glove = limb:FindFirstChild("AP_GlovePart")
                if not glove then
                    glove = Instance.new("Part")
                    glove.Name = "AP_GlovePart"
                    glove.Size = limb.Size + Vector3.new(0.06, 0.04, 0.06)
                    glove.CanCollide = false
                    glove.Massless = true
                    glove.Parent = limb

                    local weld = Instance.new("WeldConstraint")
                    weld.Part0 = limb
                    weld.Part1 = glove
                    weld.Parent = glove
                    glove.CFrame = limb.CFrame
                end
                glove.Color = color
                glove.Material = material
                glove.Transparency = 0.2
            end
        end
    end

    if Config.ButterflyKnife then
        local hand = myChar:FindFirstChild("RightHand") or myChar:FindFirstChild("Right Arm")
        if hand and hand:IsA("BasePart") then
            local knifeModel = myChar:FindFirstChild("AP_ButterflyKnife")
            if not knifeModel then
                knifeModel = Instance.new("Model")
                knifeModel.Name = "AP_ButterflyKnife"
                knifeModel.Parent = myChar

                local handle1 = Instance.new("Part")
                handle1.Name = "Handle1"
                handle1.Size = Vector3.new(0.14, 0.14, 1.1)
                handle1.CanCollide = false
                handle1.Massless = true
                handle1.Parent = knifeModel

                local blade = Instance.new("Part")
                blade.Name = "Blade"
                blade.Size = Vector3.new(0.06, 0.22, 1.35)
                blade.CanCollide = false
                blade.Massless = true
                blade.Parent = knifeModel

                local handle2 = Instance.new("Part")
                handle2.Name = "Handle2"
                handle2.Size = Vector3.new(0.14, 0.14, 1.1)
                handle2.CanCollide = false
                handle2.Massless = true
                handle2.Parent = knifeModel

                local mMain = Instance.new("Motor6D")
                mMain.Name = "MainMotor"
                mMain.Part0 = hand
                mMain.Part1 = handle1
                mMain.C0 = CFrame.new(0, -0.35, -0.45)
                mMain.Parent = handle1

                local mBlade = Instance.new("Motor6D")
                mBlade.Name = "BladeMotor"
                mBlade.Part0 = handle1
                mBlade.Part1 = blade
                mBlade.C0 = CFrame.new(0, 0, -1.15)
                mBlade.Parent = blade

                local mH2 = Instance.new("Motor6D")
                mH2.Name = "H2Motor"
                mH2.Part0 = handle1
                mH2.Part1 = handle2
                mH2.C0 = CFrame.new(0, 0.16, 0)
                mH2.Parent = handle2
            end

            local h1 = knifeModel:FindFirstChild("Handle1")
            local bl = knifeModel:FindFirstChild("Blade")
            local h2 = knifeModel:FindFirstChild("Handle2")
            if h1 and bl and h2 then
                h1.Color = Color3.fromRGB(25, 25, 30)
                h1.Material = Enum.Material.Metal
                h2.Color = Color3.fromRGB(25, 25, 30)
                h2.Material = Enum.Material.Metal
                bl.Color = color
                bl.Material = material

                local motor = h1:FindFirstChild("MainMotor")
                if motor then
                    local flip = math.sin(tick() * 4.5) * math.pi
                    motor.C0 = CFrame.new(0, -0.35, -0.5) * CFrame.Angles(flip, 0, 0)
                end
            end
        end
    end
end

local function updateSkinChanger()
    local color, material = getSkinStyle(Config.SkinPreset)
    local myChar = LocalPlayer.Character

    if Config.SkinEnabled then
        if myChar then
            local tool = myChar:FindFirstChildOfClass("Tool")
            if tool then
                paintWeaponModel(tool, color, material)
            end
        end
        if not Config.ThirdPerson then
            for _, obj in ipairs(Camera:GetChildren()) do
                if obj:IsA("Model") then
                    paintWeaponModel(obj, color, material)
                end
            end
        end
    end

    updateButterflyAndGloves(myChar, color, material)
end

-- 16. TriggerBot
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

-- 17. Физика HVH: Spinbot, SpeedHack, Bhop, RapidFire, Rage Tick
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

-- 18. Главный цикл рендера (3rd Person без рук от 1 лица + Morphs + ESP + Aimbot)
Connections.Render = RunService.RenderStepped:Connect(function()
    if IsUnloaded then return end
    Camera = Workspace.CurrentCamera
    if not Camera then return end

    local myChar = LocalPlayer.Character
    if myChar then
        applyCustomMorph(myChar)
        syncThirdPersonVisibility(myChar)
    end

    if FovCircle then
        local vp = Camera.ViewportSize
        FovCircle.Position = Vector2.new(vp.X / 2, vp.Y / 2)
        FovCircle.Radius = Config.FOVRadius
        FovCircle.Visible = Config.ShowFOV and (Config.Aimbot or Config.SilentAim)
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

-- 19. Полный Unhook
local function fullUnhook()
    if IsUnloaded then return end
    IsUnloaded = true
    SilentTargetPart = nil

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
        local oldKnife = myChar:FindFirstChild("AP_ButterflyKnife")
        if oldKnife then oldKnife:Destroy() end
        for _, desc in ipairs(myChar:GetDescendants()) do
            if desc.Name == "AP_GlovePart" then desc:Destroy() end
        end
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

