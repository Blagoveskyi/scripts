-- ArsenyProekt | Deagle Arena (Mobile Delta Executor)
-- Features: Legit/Rage Aimbot, TriggerBot, Box/Highlight ESP, Minimize Icon, Full Unhook, Client AC Filter

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- Конфигурация по умолчанию
local Config = {
    Enabled = true,
    Aimbot = true,
    AimMode = "Legit", -- "Legit" или "Rage"
    TriggerBot = true,
    TriggerDelay = 0.04, -- Задержка перед выстрелом (сек)
    ESP = true,
    WallCheck = true,
    TeamCheck = false, -- Для FFA должно быть false
    ShowFOV = true,
    FOVRadius = 115,
    LegitSmooth = 0.22, -- Чем меньше, тем плавнее (0.05 - 0.5)
    TargetPart = "Head",
    ACFilter = true
}

local Connections = {}
local EspCache = {}
local FovCircle = nil
local OldNamecall = nil
local IsUnloaded = false

-- 1. Очистка предыдущей сессии при повторном инжекте
local GUI_NAME = "ArsenyProekt_UI"
local guiParent = (gethui and gethui()) or CoreGui
local existing = guiParent:FindFirstChild(GUI_NAME)
if existing then
    existing:Destroy()
end

-- 2. Клиентский фильтр Anti-Cheat (перехват клиентского Kick и телеметрии)
if hookmetamethod and getnamecallmethod and checkcaller then
    local ok, err = pcall(function()
        OldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
            if not IsUnloaded and Config.ACFilter and not checkcaller() then
                local method = getnamecallmethod()
                if method == "Kick" or method == "kick" then
                    return nil
                end
                if method == "FireServer" and typeof(self) == "Instance" then
                    local rName = string.lower(self.Name)
                    if string.find(rName, "ban") or string.find(rName, "cheat") or string.find(rName, "detect") or string.find(rName, "log") then
                        return nil
                    end
                end
            end
            return OldNamecall(self, ...)
        end))
    end)
end

-- 3. Инициализация FOV-круга (с защитой от отсутствия Drawing API)
if typeof(Drawing) == "table" or typeof(Drawing) == "function" then
    pcall(function()
        FovCircle = Drawing.new("Circle")
        FovCircle.Thickness = 1.5
        FovCircle.NumSides = 48
        FovCircle.Radius = Config.FOVRadius
        FovCircle.Filled = false
        FovCircle.Color = Color3.fromRGB(130, 90, 255)
        FovCircle.Visible = Config.ShowFOV
    end)
end

-- 4. Построение UI (Окно + Мини-иконка AP + Unhook)
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = guiParent

-- Мини-иконка для сворачивания
local MiniIcon = Instance.new("TextButton")
MiniIcon.Name = "MiniIcon"
MiniIcon.Size = UDim2.new(0, 44, 0, 44)
MiniIcon.Position = UDim2.new(0.02, 0, 0.2, 0)
MiniIcon.BackgroundColor3 = Color3.fromRGB(22, 24, 32)
MiniIcon.Text = "AP"
MiniIcon.TextColor3 = Color3.fromRGB(145, 110, 255)
MiniIcon.Font = Enum.Font.GothamBlack
MiniIcon.TextSize = 16
MiniIcon.Visible = false
MiniIcon.Active = true
MiniIcon.Draggable = true
MiniIcon.Parent = ScreenGui

local MiniCorner = Instance.new("UICorner")
MiniCorner.CornerRadius = UDim.new(1, 0)
MiniCorner.Parent = MiniIcon

local MiniStroke = Instance.new("UIStroke")
MiniStroke.Color = Color3.fromRGB(145, 110, 255)
MiniStroke.Thickness = 1.8
MiniStroke.Parent = MiniIcon

-- Главное окно
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 210, 0, 278)
MainFrame.Position = UDim2.new(0.04, 0, 0.22, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 8)
MainCorner.Parent = MainFrame

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(45, 48, 62)
MainStroke.Thickness = 1.2
MainStroke.Parent = MainFrame

-- Шапка
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 30)
Header.BackgroundColor3 = Color3.fromRGB(26, 29, 38)
Header.BorderSizePixel = 0
Header.Parent = MainFrame

local HeaderCorner = Instance.new("UICorner")
HeaderCorner.CornerRadius = UDim.new(0, 8)
HeaderCorner.Parent = Header

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -36, 1, 0)
TitleLabel.Position = UDim2.new(0, 10, 0, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "ArsenyProekt"
TitleLabel.TextColor3 = Color3.fromRGB(240, 240, 245)
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 13
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 24, 0, 22)
MinBtn.Position = UDim2.new(1, -28, 0, 4)
MinBtn.BackgroundColor3 = Color3.fromRGB(42, 46, 58)
MinBtn.Text = "—"
MinBtn.TextColor3 = Color3.fromRGB(220, 220, 230)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 12
MinBtn.Parent = Header

local MinBtnCorner = Instance.new("UICorner")
MinBtnCorner.CornerRadius = UDim.new(0, 5)
MinBtnCorner.Parent = MinBtn

-- Логика сворачивания / разворачивания
MinBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    MiniIcon.Position = MainFrame.Position
    MiniIcon.Visible = true
end)

MiniIcon.MouseButton1Click:Connect(function()
    MiniIcon.Visible = false
    MainFrame.Position = MiniIcon.Position
    MainFrame.Visible = true
end)

-- Контейнер кнопок
local Container = Instance.new("Frame")
Container.Size = UDim2.new(1, -16, 1, -38)
Container.Position = UDim2.new(0, 8, 0, 34)
Container.BackgroundTransparency = 1
Container.Parent = MainFrame

local UIList = Instance.new("UIListLayout")
UIList.Padding = UDim.new(0, 5)
UIList.SortOrder = Enum.SortOrder.LayoutOrder
UIList.Parent = Container

local function addToggle(label, order, defaultVal, onToggle)
    local btn = Instance.new("TextButton")
    btn.LayoutOrder = order
    btn.Size = UDim2.new(1, 0, 0, 26)
    btn.BackgroundColor3 = defaultVal and Color3.fromRGB(105, 70, 215) or Color3.fromRGB(34, 37, 46)
    btn.TextColor3 = Color3.fromRGB(245, 245, 250)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 11
    btn.Text = label .. ": " .. (defaultVal and "ON" or "OFF")
    btn.Parent = Container

    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5)
    c.Parent = btn

    local state = defaultVal
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.BackgroundColor3 = state and Color3.fromRGB(105, 70, 215) or Color3.fromRGB(34, 37, 46)
        btn.Text = label .. ": " .. (state and "ON" or "OFF")
        onToggle(state)
    end)
    return btn
end

addToggle("Aimbot", 1, Config.Aimbot, function(v) Config.Aimbot = v end)

-- Кнопка переключения режима Aimbot (Legit / Rage)
local modeBtn = Instance.new("TextButton")
modeBtn.LayoutOrder = 2
modeBtn.Size = UDim2.new(1, 0, 0, 26)
modeBtn.BackgroundColor3 = Color3.fromRGB(40, 85, 140)
modeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
modeBtn.Font = Enum.Font.GothamBold
modeBtn.TextSize = 11
modeBtn.Text = "Aim Mode: " .. Config.AimMode
modeBtn.Parent = Container
local mc = Instance.new("UICorner")
mc.CornerRadius = UDim.new(0, 5)
mc.Parent = modeBtn

modeBtn.MouseButton1Click:Connect(function()
    if Config.AimMode == "Legit" then
        Config.AimMode = "Rage"
        modeBtn.BackgroundColor3 = Color3.fromRGB(175, 45, 55)
    else
        Config.AimMode = "Legit"
        modeBtn.BackgroundColor3 = Color3.fromRGB(40, 85, 140)
    end
    modeBtn.Text = "Aim Mode: " .. Config.AimMode
end)

addToggle("TriggerBot", 3, Config.TriggerBot, function(v) Config.TriggerBot = v end)
addToggle("ESP (WH)", 4, Config.ESP, function(v) Config.ESP = v end)
addToggle("WallCheck", 5, Config.WallCheck, function(v) Config.WallCheck = v end)
addToggle("TeamCheck", 6, Config.TeamCheck, function(v) Config.TeamCheck = v end)

-- Кнопка полного Unhook
local unhookBtn = Instance.new("TextButton")
unhookBtn.LayoutOrder = 7
unhookBtn.Size = UDim2.new(1, 0, 0, 28)
unhookBtn.BackgroundColor3 = Color3.fromRGB(150, 35, 45)
unhookBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
unhookBtn.Font = Enum.Font.GothamBold
unhookBtn.TextSize = 11
unhookBtn.Text = "UNHOOK (Выгрузить)"
unhookBtn.Parent = Container
local uc = Instance.new("UICorner")
uc.CornerRadius = UDim.new(0, 5)
uc.Parent = unhookBtn

-- 5. Вспомогательные функции (Visibility, Targets, ESP, TriggerBot)
local RayParams = RaycastParams.new()
RayParams.FilterType = Enum.RaycastFilterType.Exclude
RayParams.IgnoreWater = true

local function isPartVisible(part, charModel)
    if Config.AimMode == "Rage" or not Config.WallCheck then
        return true
    end
    local myChar = LocalPlayer.Character
    if not myChar then return false end

    RayParams.FilterDescendantsInstances = {myChar, charModel, Camera}
    local origin = Camera.CFrame.Position
    local dir = part.Position - origin
    local hit = Workspace:Raycast(origin, dir, RayParams)
    return hit == nil
end

local function isEnemyCharacter(model)
    if not model or not model:IsA("Model") then return false end
    if model == LocalPlayer.Character then return false end

    local hum = model:FindFirstChildOfClass("Humanoid")
    local root = model:FindFirstChild("HumanoidRootPart")
    local head = model:FindFirstChild(Config.TargetPart) or root

    if not hum or not root or not head or hum.Health <= 0 then
        return false
    end

    local plr = Players:GetPlayerFromCharacter(model)
    if plr and Config.TeamCheck and plr.Team ~= nil and plr.Team == LocalPlayer.Team then
        return false
    end

    return true, head, plr ~= nil
end

local function updateESP(targets)
    for model, hl in pairs(EspCache) do
        if not targets[model] or not Config.ESP then
            if hl then hl:Destroy() end
            EspCache[model] = nil
        end
    end

    if not Config.ESP then return end

    for model, data in pairs(targets) do
        local hl = EspCache[model]
        if not hl or not hl.Parent then
            hl = Instance.new("Highlight")
            hl.Name = "AP_ESP"
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.FillTransparency = 0.62
            hl.OutlineTransparency = 0.05
            hl.Parent = model
            EspCache[model] = hl
        end
        hl.FillColor = data.isPlayer and Color3.fromRGB(145, 95, 255) or Color3.fromRGB(255, 140, 40)
        hl.OutlineColor = Color3.fromRGB(255, 255, 255)
    end
end

local function selectTarget(targets)
    local vp = Camera.ViewportSize
    local center = Vector2.new(vp.X / 2, vp.Y / 2)
    local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

    local bestHead = nil
    local bestMetric = math.huge

    for model, data in pairs(targets) do
        local head = data.head
        if Config.AimMode == "Rage" then
            local dist3D = myRoot and (head.Position - myRoot.Position).Magnitude or 0
            if dist3D < bestMetric then
                bestMetric = dist3D
                bestHead = head
            end
        else
            local pos, onScreen = Camera:WorldToViewportPoint(head.Position)
            if onScreen and pos.Z > 0 then
                local screenDist = (Vector2.new(pos.X, pos.Y) - center).Magnitude
                if screenDist <= Config.FOVRadius and screenDist < bestMetric and isPartVisible(head, model) then
                    bestMetric = screenDist
                    bestHead = head
                end
            end
        end
    end

    return bestHead
end

-- TriggerBot: проверка луча строго из центра экрана
local lastShotTime = 0
local TriggerRayParams = RaycastParams.new()
TriggerRayParams.FilterType = Enum.RaycastFilterType.Exclude
TriggerRayParams.IgnoreWater = true

local function fireTrigger()
    local now = tick()
    if now - lastShotTime < Config.TriggerDelay then return end
    lastShotTime = now

    if mouse1click then
        mouse1click()
    else
        local vp = Camera.ViewportSize
        VirtualInputManager:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, true, game, 1)
        task.defer(function()
            VirtualInputManager:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, false, game, 1)
        end)
    end
end

local function checkTriggerBot()
    if not Config.TriggerBot then return end
    local myChar = LocalPlayer.Character
    if not myChar then return end

    local vp = Camera.ViewportSize
    local ray = Camera:ViewportPointToRay(vp.X / 2, vp.Y / 2)
    TriggerRayParams.FilterDescendantsInstances = {myChar, Camera}

    local result = Workspace:Raycast(ray.Origin, ray.Direction * 600, TriggerRayParams)
    if result and result.Instance then
        local model = result.Instance:FindFirstAncestorOfClass("Model")
        if model then
            local valid = isEnemyCharacter(model)
            if valid then
                fireTrigger()
            end
        end
    end
end

-- 6. Главный цикл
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

    -- Сбор целей (игроки + боты в Workspace)
    local targets = {}
    for _, obj in ipairs(Workspace:GetChildren()) do
        local ok, head, isPlayer = isEnemyCharacter(obj)
        if ok then
            targets[obj] = { head = head, isPlayer = isPlayer }
        end
    end

    updateESP(targets)

    if Config.Aimbot then
        local targetHead = selectTarget(targets)
        if targetHead then
            local curCF = Camera.CFrame
            local goalCF = CFrame.lookAt(curCF.Position, targetHead.Position)
            if Config.AimMode == "Rage" then
                Camera.CFrame = goalCF
            else
                Camera.CFrame = curCF:Lerp(goalCF, Config.LegitSmooth)
            end
        end
    end

    checkTriggerBot()
end)

-- 7. Функция полного Unhook
local function unhookAll()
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

    for _, hl in pairs(EspCache) do
        if hl then hl:Destroy() end
    end
    table.clear(EspCache)

    if ScreenGui then
        ScreenGui:Destroy()
    end
end

unhookBtn.MouseButton1Click:Connect(unhookAll)

