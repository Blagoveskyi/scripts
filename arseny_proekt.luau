-- ArsenyProekt v2 | Deagle Arena (Mobile Delta Executor)
-- Fixes: Touch movement lock & fake mouse removed, clean Unhook, Multi-layer TeamCheck, Smart VisibleCheck, Red/Dark UI

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- Конфигурация
local Config = {
    -- AIM
    Aimbot = true,
    AimMode = "Legit", -- "Legit" или "Rage"
    TriggerBot = true,
    TriggerDelay = 0.04,
    VisibleCheck = true, -- Только видимые цели (не через стены)
    TeamCheck = true,    -- Игнорировать тиммейтов
    ShowFOV = true,
    FOVRadius = 115,
    LegitSmooth = 0.22,
    TargetPart = "Head",

    -- VISUALS
    ESP = true,
    EnemiesOnly = true,
    BoxESP = true,
    NamesESP = true,
    HealthESP = true,
    Chams = true
}

local Connections = {}
local EspObjects = {}
local FovCircle = nil
local IsUnloaded = false

-- 1. Очистка предыдущей сессии
local GUI_NAME = "ArsenyProekt_V2"
local guiParent = (gethui and gethui()) or CoreGui
local oldGui = guiParent:FindFirstChild(GUI_NAME)
if oldGui then
    oldGui:Destroy()
end

-- 2. Инициализация FOV-круга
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

-- 3. Построение интерфейса в стиле скриншота (Dark Crimson / Red Checkboxes)
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = guiParent

-- Плавающая мини-иконка AP (когда меню свернуто)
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
MiniIcon.Draggable = true
MiniIcon.Parent = ScreenGui

local MiniCorner = Instance.new("UICorner")
MiniCorner.CornerRadius = UDim.new(1, 0)
MiniCorner.Parent = MiniIcon

local MiniStroke = Instance.new("UIStroke")
MiniStroke.Color = Color3.fromRGB(240, 35, 75)
MiniStroke.Thickness = 2
MiniStroke.Parent = MiniIcon

-- Главное окно меню
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 390, 0, 240)
MainFrame.Position = UDim2.new(0.5, -195, 0.5, -120)
MainFrame.BackgroundColor3 = Color3.fromRGB(22, 8, 14)
MainFrame.BorderSizePixel = 0
MainFrame.Draggable = true
MainFrame.Active = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = MainFrame

local MainGradient = Instance.new("UIGradient")
MainGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(38, 10, 20)),
    ColorSequenceKeypoint.new(0.6, Color3.fromRGB(18, 6, 12)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(85, 14, 30))
})
MainGradient.Rotation = 35
MainGradient.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(140, 22, 48)
MainStroke.Thickness = 1.3
MainStroke.Parent = MainFrame

-- Верхняя шапка (ArsenyProekt + кнопка сворачивания —)
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 30)
Header.BackgroundTransparency = 1
Header.Parent = MainFrame

local BrandLabel = Instance.new("TextLabel")
BrandLabel.Size = UDim2.new(0, 140, 1, 0)
BrandLabel.Position = UDim2.new(0, 12, 0, 0)
BrandLabel.BackgroundTransparency = 1
BrandLabel.Text = "ArsenyProekt"
BrandLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
BrandLabel.Font = Enum.Font.GothamBlack
BrandLabel.TextSize = 14
BrandLabel.TextXAlignment = Enum.TextXAlignment.Left
BrandLabel.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 26, 0, 22)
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

-- Левая боковая панель вкладок (AIM, VISUALS, MISC, UNHOOK)
local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 95, 1, -36)
Sidebar.Position = UDim2.new(0, 8, 0, 32)
Sidebar.BackgroundTransparency = 1
Sidebar.Parent = MainFrame

local SideList = Instance.new("UIListLayout")
SideList.Padding = UDim.new(0, 6)
SideList.SortOrder = Enum.SortOrder.LayoutOrder
SideList.Parent = Sidebar

-- Область контента справа
local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -114, 1, -38)
ContentArea.Position = UDim2.new(0, 108, 0, 32)
ContentArea.BackgroundTransparency = 1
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
    page.Parent = ContentArea

    Pages[name] = page
    SideButtons[name] = btn

    btn.MouseButton1Click:Connect(function()
        selectTab(name)
    end)

    return page
end

-- Чекбокс с красной галочкой (как на скриншоте)
local function addCheckbox(parent, col, row, text, initialVal, callback)
    local holder = Instance.new("TextButton")
    holder.Size = UDim2.new(0.48, 0, 0, 24)
    holder.Position = UDim2.new(col == 1 and 0 or 0.51, 0, 0, (row - 1) * 26)
    holder.BackgroundTransparency = 1
    holder.Text = ""
    holder.Parent = parent

    local box = Instance.new("Frame")
    box.Size = UDim2.new(0, 16, 0, 16)
    box.Position = UDim2.new(0, 0, 0.5, -8)
    box.BackgroundColor3 = Color3.fromRGB(45, 15, 25)
    box.BorderSizePixel = 0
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
    lbl.Parent = holder

    local state = initialVal
    holder.MouseButton1Click:Connect(function()
        state = not state
        check.Text = state and "✓" or ""
        callback(state)
    end)
    return holder
end

-- Вкладка 1: AIM
local AimPage = createTab("AIM", 1)
addCheckbox(AimPage, 1, 1, "Enable Aimbot", Config.Aimbot, function(v) Config.Aimbot = v end)
addCheckbox(AimPage, 1, 2, "TriggerBot", Config.TriggerBot, function(v) Config.TriggerBot = v end)
addCheckbox(AimPage, 1, 3, "VisibleCheck", Config.VisibleCheck, function(v) Config.VisibleCheck = v end)
addCheckbox(AimPage, 1, 4, "TeamCheck", Config.TeamCheck, function(v) Config.TeamCheck = v end)
addCheckbox(AimPage, 1, 5, "Show FOV", Config.ShowFOV, function(v) Config.ShowFOV = v end)

-- Переключатель режима Legit / Rage во вкладке AIM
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

-- Вкладка 2: VISUALS
local VisPage = createTab("VISUALS", 2)
addCheckbox(VisPage, 1, 1, "Enable ESP", Config.ESP, function(v) Config.ESP = v end)
addCheckbox(VisPage, 1, 2, "Enemies Only", Config.EnemiesOnly, function(v) Config.EnemiesOnly = v end)
addCheckbox(VisPage, 1, 3, "Chams (WH)", Config.Chams, function(v) Config.Chams = v end)
addCheckbox(VisPage, 1, 4, "Names", Config.NamesESP, function(v) Config.NamesESP = v end)
addCheckbox(VisPage, 1, 5, "Health Bar", Config.HealthESP, function(v) Config.HealthESP = v end)

-- Вкладка 3: MISC (с кнопкой полного Unhook)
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

-- 4. Усиленная проверка команды (TeamCheck)
local function isTeammate(plr, model)
    if not plr then return false end
    if plr == LocalPlayer then return true end

    -- Проверка 1: стандартная команда Roblox
    if LocalPlayer.Team ~= nil and plr.Team ~= nil then
        if plr.Team == LocalPlayer.Team then
            return true
        end
    end

    -- Проверка 2: цвет команды (TeamColor)
    if LocalPlayer.TeamColor and plr.TeamColor and not LocalPlayer.Neutral and not plr.Neutral then
        if plr.TeamColor == LocalPlayer.TeamColor then
            return true
        end
    end

    -- Проверка 3: атрибуты режима (Team / TeamId)
    local myTeamAttr = LocalPlayer:GetAttribute("Team") or LocalPlayer:GetAttribute("TeamId")
    local theirTeamAttr = plr:GetAttribute("Team") or plr:GetAttribute("TeamId")
    if myTeamAttr ~= nil and theirTeamAttr ~= nil and myTeamAttr == theirTeamAttr then
        return true
    end

    return false
end

-- 5. Умный VisibleCheck (игнорирует невидимые барьеры и прозрачные стекла)
local VisRayParams = RaycastParams.new()
VisRayParams.FilterType = Enum.RaycastFilterType.Exclude
VisRayParams.IgnoreWater = true

local function isTargetVisible(targetPart, targetModel)
    if not Config.VisibleCheck then
        return true
    end
    local myChar = LocalPlayer.Character
    if not myChar then return false end

    local ignoreList = {myChar, targetModel, Camera}
    local origin = Camera.CFrame.Position
    local direction = targetPart.Position - origin

    for _ = 1, 5 do
        VisRayParams.FilterDescendantsInstances = ignoreList
        local result = Workspace:Raycast(origin, direction, VisRayParams)
        if not result then
            return true
        end
        local hitPart = result.Instance
        -- Пропускаем прозрачные/неколлизионные объекты (невидимые стенки, эффекты)
        if hitPart.Transparency >= 0.75 or not hitPart.CanCollide then
            table.insert(ignoreList, hitPart)
        else
            return false
        end
    end
    return false
end

-- 6. Валидация цели
local function checkTargetModel(model)
    if not model or not model:IsA("Model") then return false end
    if model == LocalPlayer.Character then return false end

    local hum = model:FindFirstChildOfClass("Humanoid")
    local root = model:FindFirstChild("HumanoidRootPart")
    local head = model:FindFirstChild(Config.TargetPart) or root

    if not hum or not root or not head or hum.Health <= 0 then
        return false
    end

    local plr = Players:GetPlayerFromCharacter(model)
    local teammate = isTeammate(plr, model)

    if Config.TeamCheck and teammate then
        return false
    end

    return true, head, hum, plr, teammate
end

-- 7. Обновление ESP (Chams + Имя + HP)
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

            -- Chams (Highlight)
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

            -- Names + HP (BillboardGui)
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
                    local nameStr = Config.NamesESP and (info.plr and info.plr.Name or model.Name) or ""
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

-- 8. Выбор цели для Aimbot (с учетом VisibleCheck и TeamCheck)
local function getBestTarget(validTargets)
    local vp = Camera.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

    local bestHead = nil
    local bestScore = math.huge

    for model, info in pairs(validTargets) do
        if not info.teammate then
            local head = info.head
            if Config.AimMode == "Rage" then
                local dist3D = myRoot and (head.Position - myRoot.Position).Magnitude or 0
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

-- 9. Безопасный TriggerBot (БЕЗ VirtualInputManager, чтобы не блокировать сенсор и не вызывать курсор мыши)
local lastShot = 0
local TrigRayParams = RaycastParams.new()
TrigRayParams.FilterType = Enum.RaycastFilterType.Exclude
TrigRayParams.IgnoreWater = true

local function triggerShoot()
    local now = tick()
    if now - lastShot < Config.TriggerDelay then return end
    lastShot = now

    if mouse1click then
        mouse1click()
    else
        local myChar = LocalPlayer.Character
        local tool = myChar and myChar:FindFirstChildOfClass("Tool")
        if tool then
            tool:Activate()
        end
    end
end

local function updateTriggerBot()
    if not Config.TriggerBot then return end
    local myChar = LocalPlayer.Character
    if not myChar then return end

    local vp = Camera.ViewportSize
    local ray = Camera:ViewportPointToRay(vp.X / 2, vp.Y / 2)
    TrigRayParams.FilterDescendantsInstances = {myChar, Camera}

    local hit = Workspace:Raycast(ray.Origin, ray.Direction * 600, TrigRayParams)
    if hit and hit.Instance then
        local model = hit.Instance:FindFirstAncestorOfClass("Model")
        if model then
            local ok, _, _, _, teammate = checkTargetModel(model)
            if ok and not teammate then
                triggerShoot()
            end
        end
    end
end

-- 10. Основной цикл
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

    local validTargets = {}
    for _, obj in ipairs(Workspace:GetChildren()) do
        local ok, head, hum, plr, teammate = checkTargetModel(obj)
        if ok then
            validTargets[obj] = {
                head = head,
                hum = hum,
                plr = plr,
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

-- 11. Полный Unhook (без перезапуска GUI)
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

