-- ArsenyProekt v4 | Deagle Arena (Mobile Delta Executor)
-- Fixes: Multi-method TeamCheck (Player/Folder/Attributes/Game Highlight color) for both Legit & Rage,
-- BindToRenderStep camera lock (no side snapping), Dead/Lobby filtering, Zero mouse1click

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local Config = {
    Aimbot = true,
    AimMode = "Legit", -- "Legit" или "Rage"
    TriggerBot = false,
    TriggerDelay = 0.08,
    VisibleCheck = true,
    TeamCheck = true,
    ShowFOV = true,
    FOVRadius = 110,
    LegitSmooth = 0.22,
    MaxDistance = 350,
    TargetPart = "Head",

    -- VISUALS
    ESP = true,
    EnemiesOnly = true,
    Chams = true,
    NamesESP = true,
    HealthESP = true
}

local Connections = {}
local EspObjects = {}
local FovCircle = nil
local IsUnloaded = false
local RENDER_BIND_NAME = "ArsenyProekt_RenderStep"

-- 1. Очистка предыдущих версий и привязок
pcall(function() RunService:UnbindFromRenderStep(RENDER_BIND_NAME) end)

local GUI_NAME = "ArsenyProekt_V4"
local guiParent = (gethui and gethui()) or CoreGui
for _, child in ipairs(guiParent:GetChildren()) do
    if string.find(child.Name, "ArsenyProekt") then
        child:Destroy()
    end
end

-- 2. FOV-круг
if typeof(Drawing) == "table" or typeof(Drawing) == "function" then
    pcall(function()
        FovCircle = Drawing.new("Circle")
        FovCircle.Thickness = 1.5
        FovCircle.NumSides = 48
        FovCircle.Radius = Config.FOVRadius
        FovCircle.Filled = false
        FovCircle.Color = Color3.fromRGB(235, 35, 75)
        FovCircle.Visible = Config.ShowFOV
    end)
end

-- 3. UI (Touch-Safe, без перехвата джойстика)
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
MainFrame.Size = UDim2.new(0, 370, 0, 225)
MainFrame.Position = UDim2.new(0.5, -185, 0.12, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(22, 8, 14)
MainFrame.BorderSizePixel = 0
MainFrame.Active = false
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = MainFrame

local MainGradient = Instance.new("UIGradient")
MainGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(42, 10, 22)),
    ColorSequenceKeypoint.new(0.6, Color3.fromRGB(18, 6, 12)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(85, 14, 30))
})
MainGradient.Rotation = 35
MainGradient.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(140, 22, 48)
MainStroke.Thickness = 1.3
MainStroke.Parent = MainFrame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 30)
Header.BackgroundTransparency = 1
Header.Active = true
Header.Parent = MainFrame

makeMobileDraggable(Header, MainFrame)

local BrandLabel = Instance.new("TextLabel")
BrandLabel.Size = UDim2.new(0, 150, 1, 0)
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

-- Вкладка AIM
local AimPage = createTab("AIM", 1)
addCheckbox(AimPage, 1, 1, "Enable Aimbot", Config.Aimbot, function(v) Config.Aimbot = v end)
addCheckbox(AimPage, 1, 2, "TriggerBot", Config.TriggerBot, function(v) Config.TriggerBot = v end)
addCheckbox(AimPage, 1, 3, "VisibleCheck", Config.VisibleCheck, function(v) Config.VisibleCheck = v end)
addCheckbox(AimPage, 1, 4, "TeamCheck", Config.TeamCheck, function(v) Config.TeamCheck = v end)
addCheckbox(AimPage, 1, 5, "Show FOV", Config.ShowFOV, function(v) Config.ShowFOV = v end)

local ModeBtn = Instance.new("TextButton")
ModeBtn.Size = UDim2.new(0.48, 0, 0, 26)
ModeBtn.Position = UDim2.new(0.51, 0, 0, 0)
ModeBtn.BackgroundColor3 = Color3.fromRGB(238, 22, 65)
ModeBtn.Text = "Mode: " .. Config.AimMode
ModeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ModeBtn.Font = Enum.Font.GothamBold
ModeBtn.TextSize = 11
ModeBtn.Parent = AimPage
local mc = Instance.new("UICorner")
mc.CornerRadius = UDim.new(0, 6)
mc.Parent = ModeBtn

ModeBtn.MouseButton1Click:Connect(function()
    Config.AimMode = (Config.AimMode == "Legit") and "Rage" or "Legit"
    ModeBtn.Text = "Mode: " .. Config.AimMode
end)

-- Вкладка VISUALS
local VisPage = createTab("VISUALS", 2)
addCheckbox(VisPage, 1, 1, "Enable ESP", Config.ESP, function(v) Config.ESP = v end)
addCheckbox(VisPage, 1, 2, "Enemies Only", Config.EnemiesOnly, function(v) Config.EnemiesOnly = v end)
addCheckbox(VisPage, 1, 3, "Chams (WH)", Config.Chams, function(v) Config.Chams = v end)
addCheckbox(VisPage, 1, 4, "Names", Config.NamesESP, function(v) Config.NamesESP = v end)
addCheckbox(VisPage, 1, 5, "Health Bar", Config.HealthESP, function(v) Config.HealthESP = v end)

-- Вкладка MISC
local MiscPage = createTab("MISC", 3)

local UnhookBtn = Instance.new("TextButton")
UnhookBtn.Size = UDim2.new(0.95, 0, 0, 32)
UnhookBtn.Position = UDim2.new(0, 0, 0, 4)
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

-- 4. Вспомогательная функция: получение игрового маркера команды на персонаже (Highlight/Billboard/Color)
local function getCharacterTeamSignature(char)
    if not char then return nil end
    -- Проверяем встроенный в игру Highlight (не наш AP_Chams)
    for _, inst in ipairs(char:GetChildren()) do
        if inst:IsA("Highlight") and inst.Name ~= "AP_Chams" then
            return tostring(inst.OutlineColor) .. "_" .. tostring(inst.FillColor)
        end
    end
    -- Проверяем цвет текста в надголовном нике от самой игры (если есть)
    local head = char:FindFirstChild("Head")
    if head then
        for _, bb in ipairs(head:GetChildren()) do
            if bb:IsA("BillboardGui") and bb.Name ~= "AP_Tag" then
                local lbl = bb:FindFirstChildWhichIsA("TextLabel", true)
                if lbl then
                    return tostring(lbl.TextColor3)
                end
            end
        end
    end
    return nil
end

-- 5. Усиленный 5-уровневый TeamCheck (работает одинаково в Legit и Rage)
local function isTeammate(plr, targetChar)
    if not plr then return false end
    if plr == LocalPlayer then return true end

    local myChar = LocalPlayer.Character

    -- Уровень 1: Стандартная команда Roblox
    if LocalPlayer.Team ~= nil and plr.Team ~= nil then
        return plr.Team == LocalPlayer.Team
    end

    -- Уровень 2: TeamColor (если выключен Neutral)
    if not LocalPlayer.Neutral and not plr.Neutral and LocalPlayer.TeamColor == plr.TeamColor then
        return true
    end

    -- Уровень 3: Атрибуты на Player или Character (Team, TeamId, Side, Group)
    local attrKeys = {"Team", "TeamId", "Side", "Faction", "Squad"}
    for _, key in ipairs(attrKeys) do
        local myVal = LocalPlayer:GetAttribute(key) or (myChar and myChar:GetAttribute(key))
        local theirVal = plr:GetAttribute(key) or (targetChar and targetChar:GetAttribute(key))
        if myVal ~= nil and theirVal ~= nil and myVal == theirVal then
            return true
        end
    end

    -- Уровень 4: Общая папка команды в Workspace (например Workspace.Red / Workspace.Blue)
    if myChar and targetChar and myChar.Parent == targetChar.Parent and myChar.Parent ~= Workspace then
        return true
    end

    -- Уровень 5: Цвет игрового маркера (Highlight / ник над головой)
    if myChar and targetChar then
        local mySig = getCharacterTeamSignature(myChar)
        local theirSig = getCharacterTeamSignature(targetChar)
        if mySig ~= nil and theirSig ~= nil and mySig == theirSig then
            return true
        end
    end

    return false
end

-- 6. VisibleCheck (только видимые противники)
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

-- 7. Строгая валидация игрока (исключает мертвых, лобби и тиммейтов)
local function validatePlayerTarget(plr)
    if not plr or plr == LocalPlayer then return false end
    local char = plr.Character
    if not char or not char.Parent then return false end
    if char:FindFirstChildOfClass("ForceField") then return false end

    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    local head = char:FindFirstChild(Config.TargetPart) or root

    if not hum or not root or not head then return false end
    if hum.Health <= 0 or hum:GetState() == Enum.HumanoidStateType.Dead then
        return false
    end

    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return false end

    -- Отсекаем игроков, которые сидят далеко в лобби
    if (head.Position - myRoot.Position).Magnitude > Config.MaxDistance then
        return false
    end

    local teammate = isTeammate(plr, char)
    return true, char, head, hum, teammate
end

-- 8. Обновление ESP
local function clearESPForModel(model)
    local data = EspObjects[model]
    if data then
        if data.hl then data.hl:Destroy() end
        if data.bb then data.bb:Destroy() end
        EspObjects[model] = nil
    end
end

local function updateESP(validTargets)
    for model, _ in pairs(EspObjects) do
        if not validTargets[model] or not Config.ESP then
            clearESPForModel(model)
        end
    end

    if not Config.ESP then return end

    for model, info in pairs(validTargets) do
        if Config.EnemiesOnly and info.teammate then
            clearESPForModel(model)
        else
            local data = EspObjects[model]
            if not data then
                data = {}
                EspObjects[model] = data
            end

            if Config.Chams then
                if not data.hl or not data.hl.Parent then
                    local hl = Instance.new("Highlight")
                    hl.Name = "AP_Chams"
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.FillTransparency = 0.58
                    hl.OutlineTransparency = 0.05
                    hl.Parent = model
                    data.hl = hl
                end
                data.hl.FillColor = info.teammate and Color3.fromRGB(40, 180, 255) or Color3.fromRGB(240, 30, 70)
                data.hl.OutlineColor = Color3.fromRGB(255, 255, 255)
            elseif data.hl then
                data.hl:Destroy()
                data.hl = nil
            end

            if Config.NamesESP or Config.HealthESP then
                if not data.bb or not data.bb.Parent then
                    local bb = Instance.new("BillboardGui")
                    bb.Name = "AP_Tag"
                    bb.Size = UDim2.new(0, 120, 0, 32)
                    bb.StudsOffset = Vector3.new(0, 2.6, 0)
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
                    data.bb = bb
                end
                local label = data.bb:FindFirstChild("Label")
                if label then
                    local nameStr = Config.NamesESP and info.plr.Name or ""
                    local hpStr = Config.HealthESP and (" [" .. math.floor(info.hum.Health) .. " HP]") or ""
                    label.Text = nameStr .. hpStr
                end
            elseif data.bb then
                data.bb:Destroy()
                data.bb = nil
            end
        end
    end
end

-- 9. Выбор лучшей цели (Legit и Rage одинаково соблюдают TeamCheck и VisibleCheck)
local function getBestTarget(validTargets)
    local vp = Camera.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end

    local bestHead = nil
    local bestScore = math.huge

    for model, info in pairs(validTargets) do
        -- Жесткий запрет на наведение по тиммейтам в ЛЮБОМ режиме
        if not (Config.TeamCheck and info.teammate) then
            local head = info.head
            if Config.AimMode == "Rage" then
                local dist3D = (head.Position - myRoot.Position).Magnitude
                if dist3D < bestScore and isTargetVisible(head, model) then
                    bestScore = dist3D
                    bestHead = head
                end
            else
                local pos, onScreen = Camera:WorldToViewportPoint(head.Position)
                if onScreen and pos.Z > 0 then
                    local screenDist = (Vector2.new(pos.X, pos.Y) - center).Magnitude
                    if screenDist <= Config.FOVRadius and screenDist < bestScore and isTargetVisible(head, model) then
                        bestScore = screenDist
                        bestHead = head
                    end
                end
            end
        end
    end

    return bestHead
end

-- 10. Безопасный TriggerBot (только по врагам, без mouse1click)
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

    local hit = Workspace:Raycast(ray.Origin, ray.Direction * Config.MaxDistance, TrigRayParams)
    if hit and hit.Instance then
        local model = hit.Instance:FindFirstAncestorOfClass("Model")
        if model then
            local plr = Players:GetPlayerFromCharacter(model)
            if plr and plr ~= LocalPlayer then
                local ok, _, _, _, teammate = validatePlayerTarget(plr)
                if ok and not (Config.TeamCheck and teammate) then
                    lastShot = now
                    tool:Activate()
                end
            end
        end
    end
end

-- 11. Главный цикл камеры (выполняется строго после стандартного контроллера Roblox)
RunService:BindToRenderStep(RENDER_BIND_NAME, Enum.RenderPriority.Camera.Value + 1, function()
    if IsUnloaded then return end
    Camera = Workspace.CurrentCamera
    if not Camera then return end

    if FovCircle then
        local vp = Camera.ViewportSize
        FovCircle.Position = Vector2.new(vp.X / 2, vp.Y / 2)
        FovCircle.Radius = Config.FOVRadius
        FovCircle.Visible = Config.ShowFOV and Config.Aimbot and (Config.AimMode == "Legit")
    end

    -- Собираем только реальных игроков
    local validTargets = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        local ok, char, head, hum, teammate = validatePlayerTarget(plr)
        if ok then
            validTargets[char] = {
                plr = plr,
                head = head,
                hum = hum,
                teammate = teammate
            }
        end
    end

    updateESP(validTargets)

    if Config.Aimbot then
        local targetHead = getBestTarget(validTargets)
        if targetHead then
            local curCF = Camera.CFrame
            local targetCF = CFrame.lookAt(curCF.Position, targetHead.Position)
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

    pcall(function() RunService:UnbindFromRenderStep(RENDER_BIND_NAME) end)

    for _, conn in pairs(Connections) do
        if conn then conn:Disconnect() end
    end
    table.clear(Connections)

    if FovCircle then
        pcall(function() FovCircle:Remove() end)
        FovCircle = nil
    end

    for model, _ in pairs(EspObjects) do
        clearESPForModel(model)
    end
    table.clear(EspObjects)

    if ScreenGui then
        ScreenGui:Destroy()
        ScreenGui = nil
    end
end

UnhookBtn.MouseButton1Click:Connect(fullUnhook)

