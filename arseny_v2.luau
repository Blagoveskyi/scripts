-- Arseny V3.0 | Украсть яйцо (Collect Rare Pets) - Skywalk (No 3-Jump Kick), Real Speed, Auto Base Run, Egg Radar
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

-- 1. Отключение клиентского античита BAC (проверенное ядро V2.9)
local function disableClientAC()
    local ps = LocalPlayer:FindFirstChild("PlayerScripts")
    if ps then
        for _, scr in ipairs(ps:GetDescendants()) do
            if scr:IsA("LocalScript") then
                local low = string.lower(scr.Name)
                if string.find(low, "bac") or string.find(low, "anti") or string.find(low, "cheat") or string.find(low, "sec") or string.find(low, "detect") then
                    pcall(function()
                        if getconnections then
                            for _, conn in ipairs(getconnections(scr.Changed)) do
                                conn:Disable()
                            end
                        end
                        scr.Disabled = true
                    end)
                end
            end
        end
    end
end
pcall(disableClientAC)

local State = {
    -- STEAL
    FastSteal = true,
    AutoStealAura = false,
    StealRadius = 16,
    AutoBaseOnSteal = false,
    RunningToBase = false,

    -- MOVE
    SpeedEnabled = false,
    SpeedStep = 1.15, -- Реально быстрый шаг (0.75 / 1.15 / 1.65 / 2.20)
    Skywalk = false,  -- Ходьба по воздуху (заменяет InfJump без кика на 3 прыжках!)
    DoubleJump = true,
    Noclip = false,
    AntiRagdoll = true,

    -- FARM & VISUALS
    AutoCollectCash = false,
    AutoClaim2X = false,
    EggRadar = false,
    Fullbright = false,
    Unloaded = false
}

local SavedBasePos = nil
local Connections = {}
local AirPart = nil
local JumpCount = 0

-- 2. Автопоиск базы при спавне (однократно, без фонового спама)
local function detectBaseOnce()
    local myName = string.lower(LocalPlayer.Name)
    local myDisplay = string.lower(LocalPlayer.DisplayName)
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") or obj:IsA("Model") then
            local n = string.lower(obj.Name)
            if string.find(n, myName, 1, true) or string.find(n, myDisplay, 1, true) then
                local cf = obj:IsA("Model") and obj:GetPivot() or obj.CFrame
                if cf then
                    SavedBasePos = cf.Position + Vector3.new(0, 3, 0)
                    return true
                end
            end
        end
    end
    return false
end
pcall(detectBaseOnce)

-- 3. UI Arseny V3.0
local pgui = LocalPlayer:WaitForChild("PlayerGui")
local old = pgui:FindFirstChild("TouchControlPanel_Ext")
if old then old:Destroy() end

local sg = Instance.new("ScreenGui")
sg.Name = "TouchControlPanel_Ext"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.Parent = pgui

local function makeDraggable(handle, target)
    local dragging, dragInput, dragStart, startPos
    local c1 = handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = target.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    local c2 = handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement then
            dragInput = input
        end
    end)
    local c3 = UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    table.insert(Connections, c1)
    table.insert(Connections, c2)
    table.insert(Connections, c3)
end

-- Плавающая кнопка сворачивания V3
local MiniIcon = Instance.new("TextButton")
MiniIcon.Size = UDim2.new(0, 44, 0, 44)
MiniIcon.Position = UDim2.new(0.02, 0, 0.20, 0)
MiniIcon.BackgroundColor3 = Color3.fromRGB(28, 10, 16)
MiniIcon.Text = "V3.0"
MiniIcon.TextColor3 = Color3.fromRGB(240, 35, 75)
MiniIcon.Font = Enum.Font.GothamBlack
MiniIcon.TextSize = 13
MiniIcon.Visible = false
MiniIcon.Parent = sg
local mc = Instance.new("UICorner")
mc.CornerRadius = UDim.new(1, 0)
mc.Parent = MiniIcon
local ms = Instance.new("UIStroke")
ms.Color = Color3.fromRGB(240, 35, 75)
ms.Thickness = 2
ms.Parent = MiniIcon
makeDraggable(MiniIcon, MiniIcon)

-- Плавающая кнопка быстрого бега на базу
local QuickBaseBtn = Instance.new("TextButton")
QuickBaseBtn.Size = UDim2.new(0, 106, 0, 34)
QuickBaseBtn.Position = UDim2.new(0.80, 0, 0.24, 0)
QuickBaseBtn.BackgroundColor3 = Color3.fromRGB(235, 25, 65)
QuickBaseBtn.Text = "НА БАЗУ [RUN]"
QuickBaseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
QuickBaseBtn.Font = Enum.Font.GothamBlack
QuickBaseBtn.TextSize = 11
QuickBaseBtn.Parent = sg
local qc = Instance.new("UICorner")
qc.CornerRadius = UDim.new(0, 8)
qc.Parent = QuickBaseBtn
makeDraggable(QuickBaseBtn, QuickBaseBtn)

-- Плавающий индикатор радара редких яиц (сверху по центру)
local RadarLabel = Instance.new("TextLabel")
RadarLabel.Size = UDim2.new(0, 260, 0, 24)
RadarLabel.Position = UDim2.new(0.5, -130, 0.04, 0)
RadarLabel.BackgroundColor3 = Color3.fromRGB(20, 8, 14)
RadarLabel.BackgroundTransparency = 0.35
RadarLabel.Text = "EGG RADAR: поиск..."
RadarLabel.TextColor3 = Color3.fromRGB(255, 215, 60)
RadarLabel.Font = Enum.Font.GothamBlack
RadarLabel.TextSize = 11
RadarLabel.Visible = false
RadarLabel.Parent = sg
local rc = Instance.new("UICorner")
rc.CornerRadius = UDim.new(0, 6)
rc.Parent = RadarLabel

-- Главное окно Arseny V3.0
local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 400, 0, 235)
MainFrame.Position = UDim2.new(0.5, -200, 0.13, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 8, 13)
MainFrame.BorderSizePixel = 0
MainFrame.Parent = sg
local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 10)
mainCorner.Parent = MainFrame
local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(185, 25, 60)
mainStroke.Thickness = 1.4
mainStroke.Parent = MainFrame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 28)
Header.BackgroundTransparency = 1
Header.Active = true
Header.Parent = MainFrame
makeDraggable(Header, MainFrame)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(0, 230, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Arseny V3.0 | Full Edition"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 28, 0, 20)
MinBtn.Position = UDim2.new(1, -34, 0, 4)
MinBtn.BackgroundColor3 = Color3.fromRGB(235, 25, 65)
MinBtn.Text = "—"
MinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 13
MinBtn.Parent = Header
local minC = Instance.new("UICorner")
minC.CornerRadius = UDim.new(0, 5)
minC.Parent = MinBtn

MinBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    MiniIcon.Visible = true
end)
MiniIcon.MouseButton1Click:Connect(function()
    MiniIcon.Visible = false
    MainFrame.Visible = true
end)

local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 86, 1, -34)
Sidebar.Position = UDim2.new(0, 8, 0, 30)
Sidebar.BackgroundTransparency = 1
Sidebar.Parent = MainFrame
local SideList = Instance.new("UIListLayout")
SideList.Padding = UDim.new(0, 5)
SideList.SortOrder = Enum.SortOrder.LayoutOrder
SideList.Parent = Sidebar

local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -102, 1, -36)
ContentArea.Position = UDim2.new(0, 98, 0, 30)
ContentArea.BackgroundTransparency = 1
ContentArea.Parent = MainFrame

local Pages = {}
local SideButtons = {}

local function selectTab(name)
    for k, p in pairs(Pages) do p.Visible = (k == name) end
    for k, b in pairs(SideButtons) do b.BackgroundTransparency = (k == name) and 0 or 1 end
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
    btn.MouseButton1Click:Connect(function() selectTab(name) end)
    return page
end

local function addToggle(parent, col, row, text, init, cb)
    local holder = Instance.new("TextButton")
    holder.Size = UDim2.new(0.49, 0, 0, 24)
    holder.Position = UDim2.new(col == 1 and 0 or 0.50, 0, 0, (row - 1) * 27)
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
    check.Text = init and "✓" or ""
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
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = holder

    local st = init
    holder.MouseButton1Click:Connect(function()
        st = not st
        check.Text = st and "✓" or ""
        cb(st)
    end)
end

local function addBtn(parent, col, row, text, cb)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.48, 0, 0, 25)
    btn.Position = UDim2.new(col == 1 and 0 or 0.51, 0, 0, (row - 1) * 27)
    btn.BackgroundColor3 = Color3.fromRGB(238, 22, 65)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10
    btn.Parent = parent
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5)
    c.Parent = btn
    btn.MouseButton1Click:Connect(function() cb(btn) end)
    return btn
end

-- 4. Динамические циклы (подключаются только при включении функций)
local moveConn = nil
local noclipConn = nil

local function syncLoops()
    local needMove = (State.SpeedEnabled or State.RunningToBase or State.Skywalk) and not State.Unloaded
    if needMove and not moveConn then
        moveConn = RunService.Heartbeat:Connect(function()
            if State.Unloaded then return end
            local char = LocalPlayer.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if not hum or not root or hum.Health <= 0 then return end

            -- Skywalk: невидимая платформа прямо под ногами (никаких киков на 3 прыжках!)
            if State.Skywalk then
                if not AirPart or not AirPart.Parent then
                    AirPart = Instance.new("Part")
                    AirPart.Size = Vector3.new(12, 1, 12)
                    AirPart.Anchored = true
                    AirPart.Transparency = 0.85
                    AirPart.Color = Color3.fromRGB(240, 35, 75)
                    AirPart.Material = Enum.Material.Neon
                    AirPart.Parent = Workspace
                end
                AirPart.CFrame = CFrame.new(root.Position.X, root.Position.Y - 3.3, root.Position.Z)
            elseif AirPart then
                AirPart:Destroy()
                AirPart = nil
            end

            if hum.Sit or root.Anchored then return end

            -- Авто-бег к базе
            if State.RunningToBase and SavedBasePos then
                local diff = Vector3.new(SavedBasePos.X - root.Position.X, 0, SavedBasePos.Z - root.Position.Z)
                if diff.Magnitude <= 4.5 then
                    State.RunningToBase = false
                    QuickBaseBtn.Text = "НА БАЗУ [RUN]"
                    syncLoops()
                else
                    root.CFrame = root.CFrame + (diff.Unit * State.SpeedStep)
                end
                return
            end

            -- Turbo SpeedHack
            if State.SpeedEnabled and hum.MoveDirection.Magnitude > 0.08 then
                root.CFrame = root.CFrame + (hum.MoveDirection * State.SpeedStep)
            end
        end)
    elseif not needMove and moveConn then
        moveConn:Disconnect()
        moveConn = nil
        if AirPart then AirPart:Destroy() AirPart = nil end
    end

    local needNoclip = (State.Noclip or State.RunningToBase) and not State.Unloaded
    if needNoclip and not noclipConn then
        noclipConn = RunService.Stepped:Connect(function()
            local char = LocalPlayer.Character
            if not char then return end
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then
                    part.CanCollide = false
                end
            end
        end)
    elseif not needNoclip and noclipConn then
        noclipConn:Disconnect()
        noclipConn = nil
    end
end

local function toggleBaseRun()
    if not SavedBasePos then detectBaseOnce() end
    if not SavedBasePos then
        QuickBaseBtn.Text = "СНАЧАЛА SAVE!"
        task.delay(1.1, function() QuickBaseBtn.Text = "НА БАЗУ [RUN]" end)
        return
    end
    State.RunningToBase = not State.RunningToBase
    QuickBaseBtn.Text = State.RunningToBase and "СТОП БЕГ" or "НА БАЗУ [RUN]"
    syncLoops()
end

QuickBaseBtn.MouseButton1Click:Connect(toggleBaseRun)

-- 5. Вкладки меню
-- STEAL
local StealPage = createTab("STEAL", 1)
addToggle(StealPage, 1, 1, "Legit Fast Steal", State.FastSteal, function(v) State.FastSteal = v end)
addToggle(StealPage, 1, 2, "Auto Steal Aura", State.AutoStealAura, function(v) State.AutoStealAura = v end)
addToggle(StealPage, 1, 3, "Auto Base On Steal", State.AutoBaseOnSteal, function(v) State.AutoBaseOnSteal = v end)

addBtn(StealPage, 2, 1, "Save My Base", function(b)
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if root then
        SavedBasePos = root.Position
        b.Text = "Base Saved!"
        task.delay(1.2, function() if b then b.Text = "Save My Base" end end)
    end
end)
addBtn(StealPage, 2, 2, "Run To Base Now", toggleBaseRun)
addBtn(StealPage, 2, 3, "Aura Dist: " .. State.StealRadius, function(b)
    local list = {12, 16, 22, 28}
    local idx = 1
    for i, v in ipairs(list) do if v == State.StealRadius then idx = (i % #list) + 1 break end end
    State.StealRadius = list[idx]
    b.Text = "Aura Dist: " .. State.StealRadius
end)

-- MOVE
local MovePage = createTab("MOVE", 2)
addToggle(MovePage, 1, 1, "Turbo SpeedHack", State.SpeedEnabled, function(v) State.SpeedEnabled = v syncLoops() end)
addToggle(MovePage, 1, 2, "Skywalk (Воздух)", State.Skywalk, function(v) State.Skywalk = v syncLoops() end)
addToggle(MovePage, 1, 3, "Safe Double Jump", State.DoubleJump, function(v) State.DoubleJump = v end)
addToggle(MovePage, 1, 4, "Noclip (Стены)", State.Noclip, function(v) State.Noclip = v syncLoops() end)
addToggle(MovePage, 1, 5, "Anti-Ragdoll", State.AntiRagdoll, function(v) State.AntiRagdoll = v end)

addBtn(MovePage, 2, 1, "Power: " .. State.SpeedStep, function(b)
    local list = {0.75, 1.15, 1.65, 2.20}
    local idx = 1
    for i, v in ipairs(list) do if v == State.SpeedStep then idx = (i % #list) + 1 break end end
    State.SpeedStep = list[idx]
    b.Text = "Power: " .. State.SpeedStep
end)

-- FARM
local FarmPage = createTab("FARM & 2X", 3)
addToggle(FarmPage, 1, 1, "Auto Collect Cash", State.AutoCollectCash, function(v) State.AutoCollectCash = v end)
addToggle(FarmPage, 1, 2, "Auto Claim 2X GUI", State.AutoClaim2X, function(v) State.AutoClaim2X = v end)

addBtn(FarmPage, 2, 1, "Claim 2X / Free Now", function(b)
    b.Text = "Clicking..."
    for _, gui in ipairs(pgui:GetDescendants()) do
        if (gui:IsA("TextButton") or gui:IsA("ImageButton")) and gui.Visible and gui.Parent ~= MainFrame then
            local low = string.lower(gui.Name)
            local txt = gui:IsA("TextButton") and string.lower(gui.Text) or ""
            if string.find(low, "2x") or string.find(low, "claim") or string.find(txt, "2x") or string.find(txt, "claim") then
                pcall(function()
                    if firesignal then
                        firesignal(gui.MouseButton1Click)
                        firesignal(gui.Activated)
                    end
                end)
            end
        end
    end
    task.delay(0.8, function() if b then b.Text = "Claim 2X / Free Now" end end)
end)

-- VISUALS & UNHOOK
local VisPage = createTab("VISUALS", 4)
addToggle(VisPage, 1, 1, "Egg Radar (HUD)", State.EggRadar, function(v)
    State.EggRadar = v
    RadarLabel.Visible = v
end)
addToggle(VisPage, 1, 2, "Fullbright (Свет)", State.Fullbright, function(v)
    State.Fullbright = v
    if v then
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.FogEnd = 100000
    end
end)

local UnhookBtn = addBtn(VisPage, 1, 4, "UNHOOK (Выгрузить V3.0)", function()
    State.Unloaded = true
    State.SpeedEnabled = false
    State.Skywalk = false
    State.RunningToBase = false
    State.Noclip = false
    syncLoops()
    for _, c in pairs(Connections) do if c then c:Disconnect() end end
    sg:Destroy()
end)
UnhookBtn.Size = UDim2.new(0.98, 0, 0, 28)

selectTab("MOVE")

-- 6. Безопасный Double Jump (ровно 2 прыжка до касания земли — не кикает на 3 прыжках!)
local function bindHumanoid(char)
    local hum = char:WaitForChild("Humanoid", 5)
    if not hum then return end
    hum.StateChanged:Connect(function(_, newState)
        if newState == Enum.HumanoidStateType.Landed or newState == Enum.HumanoidStateType.Running then
            JumpCount = 0
        end
        if State.AntiRagdoll and (newState == Enum.HumanoidStateType.Ragdoll or newState == Enum.HumanoidStateType.FallingDown) then
            hum:ChangeState(Enum.HumanoidStateType.Running)
        end
    end)
end

if LocalPlayer.Character then task.spawn(bindHumanoid, LocalPlayer.Character) end
Connections.CharAdded = LocalPlayer.CharacterAdded:Connect(function(char)
    JumpCount = 0
    task.wait(0.2)
    pcall(disableClientAC)
    bindHumanoid(char)
end)

Connections.Jump = UserInputService.JumpRequest:Connect(function()
    if State.Unloaded or not State.DoubleJump then return end
    local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    if hum and JumpCount < 2 then
        JumpCount = JumpCount + 1
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

-- 7. Legit Fast Steal
Connections.PromptShown = ProximityPromptService.PromptShown:Connect(function(prompt)
    if State.Unloaded or not State.FastSteal then return end
    pcall(function()
        if prompt.HoldDuration > 0.08 then
            prompt.HoldDuration = 0.08
        end
    end)
end)

Connections.PromptTriggered = ProximityPromptService.PromptTriggered:Connect(function(prompt, plr)
    if State.Unloaded or plr ~= LocalPlayer then return end
    local act = string.lower((prompt.ActionText or "") .. " " .. (prompt.ObjectText or "") .. " " .. prompt.Name)
    if string.find(act, "steal") or string.find(act, "egg") or string.find(act, "grab") or string.find(act, "take") or string.find(act, "украсть") then
        if State.AutoBaseOnSteal and SavedBasePos then
            task.wait(0.2)
            State.RunningToBase = true
            QuickBaseBtn.Text = "СТОП БЕГ"
            syncLoops()
        end
    end
end)

Connections.AntiAfk = LocalPlayer.Idled:Connect(function()
    if State.Unloaded then return end
    pcall(function() VirtualUser:CaptureController() VirtualUser:ClickButton2(Vector2.new()) end)
end)

-- 8. Фоновый помощник (активен ТОЛЬКО если включены Aura / Cash / 2X / EggRadar)
task.spawn(function()
    while not State.Unloaded do
        task.wait(0.65)
        if State.Unloaded then break end

        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then continue end

        -- Auto Steal Aura
        if State.AutoStealAura and fireproximityprompt then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("ProximityPrompt") and obj.Enabled then
                    local pPart = obj.Parent and (obj.Parent:IsA("BasePart") and obj.Parent or obj.Parent:FindFirstChildWhichIsA("BasePart"))
                    if pPart and (pPart.Position - root.Position).Magnitude <= State.StealRadius then
                        local t = string.lower((obj.ActionText or "") .. " " .. (obj.ObjectText or "") .. " " .. obj.Name)
                        if string.find(t, "steal") or string.find(t, "egg") or string.find(t, "take") or string.find(t, "grab") or string.find(t, "украсть") then
                            pcall(function()
                                obj.HoldDuration = 0.08
                                fireproximityprompt(obj)
                            end)
                        end
                    end
                end
            end
        end

        -- Auto Collect Cash (только в радиусе 45 студов от игрока/базы)
        if State.AutoCollectCash and firetouchinterest then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("TouchTransmitter") and obj.Parent and obj.Parent:IsA("BasePart") then
                    local p = obj.Parent
                    if (p.Position - root.Position).Magnitude <= 45 then
                        local low = string.lower(p.Name .. " " .. (p.Parent and p.Parent.Name or ""))
                        if string.find(low, "collect") or string.find(low, "cash") or string.find(low, "money") then
                            pcall(function()
                                firetouchinterest(root, p, 0)
                                firetouchinterest(root, p, 1)
                            end)
                        end
                    end
                end
            end
        end

        -- Auto Claim 2X GUI
        if State.AutoClaim2X and firesignal then
            for _, gui in ipairs(pgui:GetDescendants()) do
                if (gui:IsA("TextButton") or gui:IsA("ImageButton")) and gui.Visible then
                    local low = string.lower(gui.Name)
                    local txt = gui:IsA("TextButton") and string.lower(gui.Text) or ""
                    if string.find(low, "2x") or string.find(txt, "claim") then
                        pcall(function() firesignal(gui.MouseButton1Click) end)
                    end
                end
            end
        end

        -- Egg Radar HUD
        if State.EggRadar then
            local bestName, bestDist = nil, math.huge
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("Model") or obj:IsA("BasePart") then
                    local low = string.lower(obj.Name)
                    if string.find(low, "trex") or string.find(low, "secret") or string.find(low, "mythic") or string.find(low, "god") or string.find(low, "egg") then
                        if not obj:FindFirstAncestorOfClass("Player") and not Players:GetPlayerFromCharacter(obj) then
                            local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
                            if part then
                                local d = (part.Position - root.Position).Magnitude
                                if d < bestDist then
                                    bestDist = d
                                    bestName = obj.Name
                                end
                            end
                        end
                    end
                end
            end
            if bestName then
                RadarLabel.Text = "EGG: " .. bestName .. " [" .. math.floor(bestDist) .. "m]"
            else
                RadarLabel.Text = "EGG RADAR: редких яиц рядом нет"
            end
        end
    end
end)

