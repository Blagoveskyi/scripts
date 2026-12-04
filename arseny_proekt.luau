-- ArsenyProekt v5 | Deagle Arena (Mobile Delta Executor)
-- Full Suite: Legit/Rage Aimbot, TriggerBot, Chams + 2D Box + Tracers + HP, CFrame SpeedHack, Bhop, RapidFire, Clean Unhook

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Config = {
    -- AIM
    Aimbot = true,
    AimMode = "Legit", -- "Legit" или "Rage"
    TriggerBot = false,
    TriggerDelay = 0.06,
    VisibleCheck = true,
    TeamCheck = true,
    ShowFOV = true,
    FOVRadius = 120,
    LegitSmooth = 0.24,
    TargetPart = "Head", -- "Head" или "HumanoidRootPart"

    -- VISUALS
    ESP = true,
    EnemiesOnly = true,
    Chams = true,
    Box2D = true,
    Tracers = false,
    NamesESP = true,
    HealthESP = true,

    -- MISC / RAGE MOVEMENT
    SpeedHack = false,
    SpeedValue = 28, -- Скорость передвижения (16 = стандарт)
    Bhop = false,
    RapidFire = false
}

local Connections = {}
local EspCache = {}
local FovCircle = nil
local IsUnloaded = false

-- 1. Очистка старых копий
local GUI_NAME = "ArsenyProekt_V5"
local guiParent = (gethui and gethui()) or CoreGui
for _, child in ipairs(guiParent:GetChildren()) do
    if string.find(child.Name, "ArsenyProekt") then
        child:Destroy()
    end
end

local hasDrawing = (typeof(Drawing) == "table" or typeof(Drawing) == "function")

-- 2. Инициализация FOV-круга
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

-- 3. UI (Touch-Safe, темно-бордовый стиль с красными чекбоксами и мини-иконкой AP)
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
MainFrame.Size = UDim2.new(0, 390, 0, 235)
MainFrame.Position = UDim2.new(0.5, -195, 0.12, 0)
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
BrandLabel.Size = UDim2.new(0, 160, 1, 0)
BrandLabel.Position = UDim2.new(0, 12, 0, 0)
BrandLabel.BackgroundTransparency = 1
BrandLabel.Text = "ArsenyProekt"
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
Sidebar.Size = UDim2.new(0, 90, 1, -36)
Sidebar.Position = UDim2.new(0, 8, 0, 32)
Sidebar.BackgroundTransparency = 1
Sidebar.Active = false
Sidebar.Parent = MainFrame

local SideList = Instance.new("UIListLayout")
SideList.Padding = UDim.new(0, 6)
SideList.SortOrder = Enum.SortOrder.LayoutOrder
SideList.Parent = Sidebar

local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -108, 1, -38)
ContentArea.Position = UDim2.new(0, 104, 0, 32)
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
    btn.Size = UDim2.new(1, 0, 0, 28)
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

-- Вкладка 1: AIM
local AimPage = createTab("AIM", 1)
addCheckbox(AimPage, 1, 1, "Enable Aimbot", Config.Aimbot, function(v) Config.Aimbot = v end)
addCheckbox(AimPage, 1, 2, "TriggerBot", Config.TriggerBot, function(v) Config.TriggerBot = v end)
addCheckbox(AimPage, 1, 3, "VisibleCheck", Config.VisibleCheck, function(v) Config.VisibleCheck = v end)
addCheckbox(AimPage, 1, 4, "TeamCheck", Config.TeamCheck, function(v) Config.TeamCheck = v end)
addCheckbox(AimPage, 1, 5, "Show FOV", Config.ShowFOV, function(v) Config.ShowFOV = v end)

addActionButton(AimPage, 2, 1, "Mode: " .. Config.AimMode, function(btn)
    Config.AimMode = (Config.AimMode == "Legit") and "Rage" or "Legit"
    btn.Text = "Mode: " .. Config.AimMode
end)

addActionButton(AimPage, 2, 2, "Bone: " .. Config.TargetPart, function(btn)
    Config.TargetPart = (Config.TargetPart == "Head") and "HumanoidRootPart" or "Head"
    btn.Text = "Bone: " .. (Config.TargetPart == "Head" and "Head" or "Body")
end)

addActionButton(AimPage, 2, 3, "FOV: " .. Config.FOVRadius, function(btn)
    local sizes = {80, 120, 180, 260}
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

-- Вкладка 2: VISUALS
local VisPage = createTab("VISUALS", 2)
addCheckbox(VisPage, 1, 1, "Enable ESP", Config.ESP, function(v) Config.ESP = v end)
addCheckbox(VisPage, 1, 2, "Enemies Only", Config.EnemiesOnly, function(v) Config.EnemiesOnly = v end)
addCheckbox(VisPage, 1, 3, "Chams (WH)", Config.Chams, function(v) Config.Chams = v end)
addCheckbox(VisPage, 1, 4, "2D Box", Config.Box2D, function(v) Config.Box2D = v end)
addCheckbox(VisPage, 1, 5, "Tracers", Config.Tracers, function(v) Config.Tracers = v end)
addCheckbox(VisPage, 2, 1, "Names", Config.NamesESP, function(v) Config.NamesESP = v end)
addCheckbox(VisPage, 2, 2, "Health HP", Config.HealthESP, function(v) Config.HealthESP = v end)

-- Вкладка 3: MISC (SpeedHack, Bhop, RapidFire, Unhook)
local MiscPage = createTab("MISC", 3)
addCheckbox(MiscPage, 1, 1, "SpeedHack", Config.SpeedHack, function(v) Config.SpeedHack = v end)
addCheckbox(MiscPage, 1, 2, "Auto Bhop", Config.Bhop, function(v) Config.Bhop = v end)
addCheckbox(MiscPage, 1, 3, "Rapid Fire", Config.RapidFire, function(v) Config.RapidFire = v end)

addActionButton(MiscPage, 2, 1, "Speed: " .. Config.SpeedValue, function(btn)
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

local UnhookBtn = Instance.new("TextButton")
UnhookBtn.Size = UDim2.new(0.98, 0, 0, 30)
UnhookBtn.Position = UDim2.new(0, 0, 1, -34)
UnhookBtn.BackgroundColor3 = Color3.fromRGB(210, 25, 55)
UnhookBtn.Text = "UNHOOK (Выгрузить чит)"
UnhookBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
UnhookBtn.Font = Enum.Font.GothamBlack
UnhookBtn.TextSize = 12
UnhookBtn.Parent = MiscPage
local uc = Instance.new("UICorner")
uc.CornerRadius = UDim.new(0, 6)
uc.Parent = UnhookBtn

selectTab("AIM")

-- 4. Определение команды (проверяет Player.Team, TeamColor, атрибуты и встроенные Highlight-маркеры)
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

-- 5. VisibleCheck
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

-- 6. Валидация модели (работает и для Players, и для моделей в Workspace)
local function checkModel(model)
    if not model or not model:IsA("Model") then return false end
    if model == LocalPlayer.Character then return false end

    local hum = model:FindFirstChildOfClass("Humanoid")
    local root = model:FindFirstChild("HumanoidRootPart")
    local head = model:FindFirstChild("Head")
    local targetPart = model:FindFirstChild(Config.TargetPart) or head or root

    if not hum or not root or not targetPart then return false end
    if hum.Health <= 0 or hum:GetState() == Enum.HumanoidStateType.Dead then return false end

    local plr = Players:GetPlayerFromCharacter(model)
    local teammate = isTeammate(plr, model)

    return true, targetPart, head or root, root, hum, plr, teammate
end

-- 7. Управление ESP (Chams + 2D Box + Tracers + Names/HP)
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

    for model, info in pairs(validModels) do
        if Config.EnemiesOnly and info.teammate then
            removeEspEntry(model)
        else
            local entry = EspCache[model]
            if not entry then
                entry = {}
                EspCache[model] = entry
            end

            local mainColor = info.teammate and Color3.fromRGB(45, 175, 255) or Color3.fromRGB(240, 30, 70)

            -- Chams
            if Config.Chams then
                if not entry.hl or not entry.hl.Parent then
                    local hl = Instance.new("Highlight")
                    hl.Name = "AP_Chams"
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

            -- Names + HP
            if Config.NamesESP or Config.HealthESP then
                if not entry.bb or not entry.bb.Parent then
                    local bb = Instance.new("BillboardGui")
                    bb.Name = "AP_Tag"
                    bb.Size = UDim2.new(0, 130, 0, 32)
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
                    label.Text = n .. h
                end
            elseif entry.bb then
                entry.bb:Destroy()
                entry.bb = nil
            end

            -- Drawing 2D Box & Tracers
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

-- 8. Выбор цели для Aimbot
local function getBestTarget(validModels)
    local vp = Camera.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")

    local bestPart = nil
    local bestScore = math.huge

    for model, info in pairs(validModels) do
        if not (Config.TeamCheck and info.teammate) then
            local part = info.targetPart
            if Config.AimMode == "Rage" then
                local dist3D = myRoot and (part.Position - myRoot.Position).Magnitude or 0
                if dist3D < bestScore and isTargetVisible(part, model) then
                    bestScore = dist3D
                    bestPart = part
                end
            else
                local pos, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen and pos.Z > 0 then
                    local screenDist = (Vector2.new(pos.X, pos.Y) - center).Magnitude
                    if screenDist <= Config.FOVRadius and screenDist < bestScore and isTargetVisible(part, model) then
                        bestScore = screenDist
                        bestPart = part
                    end
                end
            end
        end
    end

    return bestPart
end

-- 9. TriggerBot (безопасный, через Tool:Activate)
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
            local ok, _, _, _, _, _, teammate = checkModel(model)
            if ok and not (Config.TeamCheck and teammate) then
                lastShot = now
                tool:Activate()
            end
        end
    end
end

-- 10. CFrame SpeedHack + Auto Bhop + Rapid Fire (физика на Heartbeat)
Connections.Physics = RunService.Heartbeat:Connect(function(dt)
    if IsUnloaded then return end
    local myChar = LocalPlayer.Character
    if not myChar then return end

    local hum = myChar:FindFirstChildOfClass("Humanoid")
    local root = myChar:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return end

    -- SpeedHack через безопасный сдвиг по вектору MoveDirection (не трогает WalkSpeed)
    if Config.SpeedHack and hum.MoveDirection.Magnitude > 0 then
        local extraSpeed = math.max(0, Config.SpeedValue - 16)
        root.CFrame = root.CFrame + (hum.MoveDirection * extraSpeed * dt)
    end

    -- Auto Bhop
    if Config.Bhop and hum.MoveDirection.Magnitude > 0 then
        if hum.FloorMaterial ~= Enum.Material.Air then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end

    -- Rapid Fire (ускорение активации оружия при зажатии)
    if Config.RapidFire then
        local tool = myChar:FindFirstChildOfClass("Tool")
        if tool and tool.Enabled then
            tool:Activate()
        end
    end
end)

-- 11. Главный цикл рендера (ESP + Aimbot + TriggerBot)
Connections.Render = RunService.RenderStepped:Connect(function()
    if IsUnloaded then return end
    Camera = Workspace.CurrentCamera
    if not Camera then return end

    if FovCircle then
        local vp = Camera.ViewportSize
        FovCircle.Position = Vector2.new(vp.X / 2, vp.Y / 2)
        FovCircle.Radius = Config.FOVRadius
        FovCircle.Visible = Config.ShowFOV and Config.Aimbot and (Config.AimMode == "Legit")
    end

    -- Универсальный сбор целей: проверяем и Players, и прямых детей Workspace
    local validModels = {}
    local seen = {}

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local ok, targetPart, head, root, hum, p, teammate = checkModel(plr.Character)
            if ok then
                validModels[plr.Character] = {
                    targetPart = targetPart, head = head, root = root,
                    hum = hum, plr = p, teammate = teammate
                }
                seen[plr.Character] = true
            end
        end
    end

    for _, obj in ipairs(Workspace:GetChildren()) do
        if not seen[obj] and obj:IsA("Model") then
            local ok, targetPart, head, root, hum, p, teammate = checkModel(obj)
            if ok then
                validModels[obj] = {
                    targetPart = targetPart, head = head, root = root,
                    hum = hum, plr = p, teammate = teammate
                }
            end
        end
    end

    updateESP(validModels)

    if Config.Aimbot then
        local targetPart = getBestTarget(validModels)
        if targetPart then
            local curCF = Camera.CFrame
            local targetCF = CFrame.lookAt(curCF.Position, targetPart.Position)
            if Config.AimMode == "Rage" then
                Camera.CFrame = targetCF
            else
                Camera.CFrame = curCF:Lerp(targetCF, Config.LegitSmooth)
            end
        end
    end

    updateTriggerBot()
end)

-- 12. Полный Unhook
local function fullUnhook()
    if IsUnloaded then return end
    IsUnloaded = true

    for _, conn in pairs(Connections) do
        if conn then conn:Disconnect() end
    end
    table.clear(Connections)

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

