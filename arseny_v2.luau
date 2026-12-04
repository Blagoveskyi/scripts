-- Arseny V2.6 | Украсть яйцо (Collect Rare Pets) - Fast TP, Real SpeedHack, Safe InfJump (No Fall Death)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

-- 1. Отключение клиентских проверок BAC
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

local Config = {
    -- STEAL & BASE
    FastSteal = true,
    AutoStealAura = false,
    StealRadius = 18,
    AutoFastTPBase = false,
    FastTPDuration = 0.35, -- Перелёт на базу за 0.35 сек

    -- MOVEMENT
    SpeedHack = false,
    SpeedValue = 135, -- Реальная высокая скорость (85 / 135 / 190 / 260)
    Noclip = false,
    InfJump = true,
    NoFallDeath = true,
    AirHover = false,
    AntiRagdoll = true,

    -- FARM
    AutoCollectCash = true,
    AutoClaimGUI = false,

    -- VISUALS
    EggESP = true,
    PlayerESP = false,
    Fullbright = false
}

local Connections = {}
local EspCache = {}
local SavedBaseCFrame = nil
local IsUnloaded = false
local IsMovingToBase = false

-- 2. Автопоиск базы игрока
local function autoDetectBase()
    local myName = string.lower(LocalPlayer.Name)
    local myDisplay = string.lower(LocalPlayer.DisplayName)
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") or obj:IsA("Model") then
            local n = string.lower(obj.Name)
            if string.find(n, myName, 1, true) or string.find(n, myDisplay, 1, true) then
                local cf = obj:IsA("Model") and obj:GetPivot() or obj.CFrame
                if cf then
                    SavedBaseCFrame = cf + Vector3.new(0, 4, 0)
                    return true
                end
            end
        end
    end
    return false
end
pcall(autoDetectBase)

-- 3. UI Arseny V2.6 внутри PlayerGui
local pgui = LocalPlayer:WaitForChild("PlayerGui")
local GUI_NAME = "TouchControlPanel_Ext"
local old = pgui:FindFirstChild(GUI_NAME)
if old then old:Destroy() end

local sg = Instance.new("ScreenGui")
sg.Name = GUI_NAME
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.Parent = pgui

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

-- Fast TP на базу (сверхбыстрый Tween за 0.35 сек сквозь стены + обнуление скорости в конце)
local function fastTPToBase()
    if IsMovingToBase then return end
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end

    if not SavedBaseCFrame then
        autoDetectBase()
    end
    if not SavedBaseCFrame then return end

    IsMovingToBase = true
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            p.CanCollide = false
        end
    end
    root.AssemblyLinearVelocity = Vector3.zero

    local tween = TweenService:Create(
        root,
        TweenInfo.new(Config.FastTPDuration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {CFrame = SavedBaseCFrame}
    )
    tween:Play()
    tween.Completed:Connect(function()
        if root and root.Parent then
            root.AssemblyLinearVelocity = Vector3.zero
        end
        IsMovingToBase = false
    end)
end

-- Мгновенный Instant TP в 1 кадр
local function instantTPToBase()
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    if not SavedBaseCFrame then autoDetectBase() end
    if SavedBaseCFrame then
        root.AssemblyLinearVelocity = Vector3.zero
        root.CFrame = SavedBaseCFrame
    end
end

-- Плавающая кнопка сворачивания V2.6
local MiniIcon = Instance.new("TextButton")
MiniIcon.Size = UDim2.new(0, 44, 0, 44)
MiniIcon.Position = UDim2.new(0.02, 0, 0.20, 0)
MiniIcon.BackgroundColor3 = Color3.fromRGB(32, 10, 18)
MiniIcon.Text = "V2.6"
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
makeMobileDraggable(MiniIcon, MiniIcon)

-- Плавающая быстрая кнопка FAST TP НА БАЗУ
local QuickBaseBtn = Instance.new("TextButton")
QuickBaseBtn.Size = UDim2.new(0, 112, 0, 34)
QuickBaseBtn.Position = UDim2.new(0.80, 0, 0.24, 0)
QuickBaseBtn.BackgroundColor3 = Color3.fromRGB(235, 25, 65)
QuickBaseBtn.Text = "FAST TP БАЗА"
QuickBaseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
QuickBaseBtn.Font = Enum.Font.GothamBlack
QuickBaseBtn.TextSize = 11
QuickBaseBtn.Parent = sg
local qc = Instance.new("UICorner")
qc.CornerRadius = UDim.new(0, 8)
qc.Parent = QuickBaseBtn
makeMobileDraggable(QuickBaseBtn, QuickBaseBtn)
QuickBaseBtn.MouseButton1Click:Connect(fastTPToBase)

-- Основное окно меню
local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 395, 0, 235)
MainFrame.Position = UDim2.new(0.5, -197, 0.12, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(22, 8, 14)
MainFrame.BorderSizePixel = 0
MainFrame.Parent = sg

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 10)
mainCorner.Parent = MainFrame

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(165, 25, 55)
mainStroke.Thickness = 1.4
mainStroke.Parent = MainFrame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 28)
Header.BackgroundTransparency = 1
Header.Active = true
Header.Parent = MainFrame
makeMobileDraggable(Header, MainFrame)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(0, 220, 1, 0)
Title.Position = UDim2.new(0, 12, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Arseny V2.6 | Egg Steal"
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
Sidebar.Size = UDim2.new(0, 88, 1, -34)
Sidebar.Position = UDim2.new(0, 8, 0, 30)
Sidebar.BackgroundTransparency = 1
Sidebar.Parent = MainFrame

local SideList = Instance.new("UIListLayout")
SideList.Padding = UDim.new(0, 5)
SideList.SortOrder = Enum.SortOrder.LayoutOrder
SideList.Parent = Sidebar

local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -104, 1, -36)
ContentArea.Position = UDim2.new(0, 100, 0, 30)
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

local function addCheckbox(parent, col, row, text, initialVal, callback)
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
    lbl.TextSize = 10
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = holder

    local state = initialVal
    holder.MouseButton1Click:Connect(function()
        state = not state
        check.Text = state and "✓" or ""
        callback(state)
    end)
end

local function addActionButton(parent, col, row, text, callback)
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
    btn.MouseButton1Click:Connect(function() callback(btn) end)
end

-- Вкладка 1: STEAL
local StealPage = createTab("STEAL", 1)
addCheckbox(StealPage, 1, 1, "Legit Fast Steal", Config.FastSteal, function(v) Config.FastSteal = v end)
addCheckbox(StealPage, 1, 2, "Auto Steal Aura", Config.AutoStealAura, function(v) Config.AutoStealAura = v end)
addCheckbox(StealPage, 1, 3, "Auto Fast TP Base", Config.AutoFastTPBase, function(v) Config.AutoFastTPBase = v end)

addActionButton(StealPage, 2, 1, "Save My Base", function(btn)
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if root then
        SavedBaseCFrame = root.CFrame + Vector3.new(0, 2, 0)
        btn.Text = "Base Saved!"
        task.delay(1.2, function() if btn then btn.Text = "Save My Base" end end)
    end
end)

addActionButton(StealPage, 2, 2, "Fast TP Base (0.35s)", fastTPToBase)
addActionButton(StealPage, 2, 3, "Instant TP Base", instantTPToBase)

-- Вкладка 2: MOVE
local MovePage = createTab("MOVE", 2)
addCheckbox(MovePage, 1, 1, "Turbo SpeedHack", Config.SpeedHack, function(v) Config.SpeedHack = v end)
addCheckbox(MovePage, 1, 2, "Noclip (Стены)", Config.Noclip, function(v) Config.Noclip = v end)
addCheckbox(MovePage, 1, 3, "Safe Inf Jump", Config.InfJump, function(v) Config.InfJump = v end)
addCheckbox(MovePage, 1, 4, "Air Hover (Висеть)", Config.AirHover, function(v) Config.AirHover = v end)
addCheckbox(MovePage, 1, 5, "Anti-Ragdoll", Config.AntiRagdoll, function(v) Config.AntiRagdoll = v end)

addActionButton(MovePage, 2, 1, "Speed: " .. Config.SpeedValue, function(btn)
    local sp = {85, 135, 190, 260, 340}
    local idx = 1
    for i, v in ipairs(sp) do if v == Config.SpeedValue then idx = (i % #sp) + 1 break end end
    Config.SpeedValue = sp[idx]
    btn.Text = "Speed: " .. Config.SpeedValue
end)

addActionButton(MovePage, 2, 2, "TP Speed: " .. Config.FastTPDuration .. "s", function(btn)
    local durs = {0.15, 0.35, 0.60, 1.0}
    local idx = 1
    for i, v in ipairs(durs) do if v == Config.FastTPDuration then idx = (i % #durs) + 1 break end end
    Config.FastTPDuration = durs[idx]
    btn.Text = "TP Speed: " .. Config.FastTPDuration .. "s"
end)

-- Вкладка 3: FARM
local FarmPage = createTab("FARM", 3)
addCheckbox(FarmPage, 1, 1, "Auto Collect Cash", Config.AutoCollectCash, function(v) Config.AutoCollectCash = v end)
addCheckbox(FarmPage, 1, 2, "Auto Claim 2X GUI", Config.AutoClaimGUI, function(v) Config.AutoClaimGUI = v end)

addActionButton(FarmPage, 2, 1, "Claim 2X / Free Now", function(btn)
    btn.Text = "Clicking..."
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
    task.delay(0.8, function() if btn then btn.Text = "Claim 2X / Free Now" end end)
end)

-- Вкладка 4: VISUALS & UNHOOK
local VisPage = createTab("VISUALS", 4)
addCheckbox(VisPage, 1, 1, "Rare Egg ESP", Config.EggESP, function(v) Config.EggESP = v end)
addCheckbox(VisPage, 1, 2, "Players ESP", Config.PlayerESP, function(v) Config.PlayerESP = v end)
addCheckbox(VisPage, 1, 3, "Fullbright (Свет)", Config.Fullbright, function(v)
    Config.Fullbright = v
    if v then
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.FogEnd = 100000
    end
end)

local UnhookBtn = Instance.new("TextButton")
UnhookBtn.Size = UDim2.new(0.98, 0, 0, 28)
UnhookBtn.Position = UDim2.new(0, 0, 0, 115)
UnhookBtn.BackgroundColor3 = Color3.fromRGB(210, 25, 55)
UnhookBtn.Text = "UNHOOK (Выгрузить Arseny V2.6)"
UnhookBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
UnhookBtn.Font = Enum.Font.GothamBlack
UnhookBtn.TextSize = 11
UnhookBtn.Parent = VisPage
local uc = Instance.new("UICorner")
uc.CornerRadius = UDim.new(0, 6)
uc.Parent = UnhookBtn

selectTab("MOVE")

-- 4. Legit Fast Steal (без десинхрона и Failed при сдаче на базу)
Connections.PromptShown = ProximityPromptService.PromptShown:Connect(function(prompt)
    if IsUnloaded or not Config.FastSteal then return end
    pcall(function()
        if prompt.HoldDuration > 0.06 then
            prompt.HoldDuration = 0.06
        end
    end)
end)

Connections.PromptTriggered = ProximityPromptService.PromptTriggered:Connect(function(prompt, plr)
    if IsUnloaded or plr ~= LocalPlayer then return end
    local act = string.lower((prompt.ActionText or "") .. " " .. (prompt.ObjectText or "") .. " " .. prompt.Name)
    if string.find(act, "steal") or string.find(act, "egg") or string.find(act, "grab") or string.find(act, "take") or string.find(act, "украсть") then
        if Config.AutoFastTPBase then
            task.wait(0.25)
            fastTPToBase()
        end
    end
end)

-- 5. Safe Infinite Jump (сброс падения, чтобы не убивало после 4-го прыжка)
Connections.Jump = UserInputService.JumpRequest:Connect(function()
    if IsUnloaded or not Config.InfJump then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then
        local v = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(v.X, 52, v.Z)
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

Connections.AntiAfk = LocalPlayer.Idled:Connect(function()
    if IsUnloaded then return end
    pcall(function() VirtualUser:CaptureController() VirtualUser:ClickButton2(Vector2.new()) end)
end)

Connections.CharAdded = LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.2)
    pcall(disableClientAC)
end)

-- 6. Фоновый цикл: Auto Steal Aura, Auto Collect Cash, Auto Claim 2X
task.spawn(function()
    while not IsUnloaded do
        task.wait(0.35)
        if IsUnloaded then break end

        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")

        if root and Config.AutoStealAura and fireproximityprompt then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("ProximityPrompt") and obj.Enabled then
                    local pPart = obj.Parent and (obj.Parent:IsA("BasePart") and obj.Parent or obj.Parent:FindFirstChildWhichIsA("BasePart"))
                    if pPart and (pPart.Position - root.Position).Magnitude <= Config.StealRadius then
                        local textAll = string.lower((obj.ActionText or "") .. " " .. (obj.ObjectText or "") .. " " .. obj.Name)
                        if string.find(textAll, "steal") or string.find(textAll, "egg") or string.find(textAll, "take") or string.find(textAll, "grab") or string.find(textAll, "украсть") then
                            pcall(function()
                                obj.HoldDuration = 0.06
                                fireproximityprompt(obj)
                            end)
                        end
                    end
                end
            end
        end

        if root and Config.AutoCollectCash and firetouchinterest then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if obj:IsA("TouchTransmitter") and obj.Parent and obj.Parent:IsA("BasePart") then
                    local p = obj.Parent
                    local low = string.lower(p.Name .. " " .. (p.Parent and p.Parent.Name or ""))
                    if string.find(low, "collect") or string.find(low, "cash") or string.find(low, "money") or string.find(low, "coin") then
                        pcall(function()
                            firetouchinterest(root, p, 0)
                            firetouchinterest(root, p, 1)
                        end)
                    end
                end
            end
        end

        if Config.AutoClaimGUI and firesignal then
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
    end
end)

-- 7. Billboard ESP (внутри PlayerGui)
local function clearAllESP()
    for _, bb in pairs(EspCache) do
        if bb then bb:Destroy() end
    end
    table.clear(EspCache)
end

task.spawn(function()
    while not IsUnloaded do
        task.wait(0.7)
        if IsUnloaded then break end

        for inst, bb in pairs(EspCache) do
            if not inst or not inst.Parent then
                if bb then bb:Destroy() end
                EspCache[inst] = nil
            end
        end

        local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

        if Config.EggESP then
            for _, obj in ipairs(Workspace:GetDescendants()) do
                if (obj:IsA("Model") or obj:IsA("BasePart")) and not EspCache[obj] then
                    local low = string.lower(obj.Name)
                    if string.find(low, "egg") or string.find(low, "trex") or string.find(low, "secret") or string.find(low, "mythic") or string.find(low, "god") then
                        if not obj:FindFirstAncestorOfClass("Player") and not Players:GetPlayerFromCharacter(obj) then
                            local targetPart = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
                            if targetPart then
                                local bb = Instance.new("BillboardGui")
                                bb.Size = UDim2.new(0, 140, 0, 26)
                                bb.StudsOffset = Vector3.new(0, 2.5, 0)
                                bb.AlwaysOnTop = true
                                bb.Adornee = targetPart
                                bb.Parent = sg

                                local lbl = Instance.new("TextLabel")
                                lbl.Name = "Tag"
                                lbl.Size = UDim2.new(1, 0, 1, 0)
                                lbl.BackgroundTransparency = 1
                                lbl.Text = obj.Name
                                lbl.TextColor3 = Color3.fromRGB(255, 215, 50)
                                lbl.TextStrokeTransparency = 0.2
                                lbl.Font = Enum.Font.GothamBlack
                                lbl.TextSize = 11
                                lbl.Parent = bb

                                EspCache[obj] = bb
                            end
                        end
                    end
                end
            end
        end

        if Config.PlayerESP then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and plr.Character and not EspCache[plr.Character] then
                    local head = plr.Character:FindFirstChild("Head")
                    if head then
                        local bb = Instance.new("BillboardGui")
                        bb.Size = UDim2.new(0, 130, 0, 24)
                        bb.StudsOffset = Vector3.new(0, 2.5, 0)
                        bb.AlwaysOnTop = true
                        bb.Adornee = head
                        bb.Parent = sg

                        local lbl = Instance.new("TextLabel")
                        lbl.Name = "Tag"
                        lbl.Size = UDim2.new(1, 0, 1, 0)
                        lbl.BackgroundTransparency = 1
                        lbl.Text = plr.Name
                        lbl.TextColor3 = Color3.fromRGB(245, 45, 85)
                        lbl.TextStrokeTransparency = 0.2
                        lbl.Font = Enum.Font.GothamBold
                        lbl.TextSize = 11
                        lbl.Parent = bb

                        EspCache[plr.Character] = bb
                    end
                end
            end
        end

        for inst, bb in pairs(EspCache) do
            local isPlr = Players:GetPlayerFromCharacter(inst) ~= nil
            if (isPlr and not Config.PlayerESP) or (not isPlr and not Config.EggESP) then
                bb:Destroy()
                EspCache[inst] = nil
            elseif myRoot and bb.Adornee and bb.Adornee:IsA("BasePart") then
                local dist = math.floor((bb.Adornee.Position - myRoot.Position).Magnitude)
                local lbl = bb:FindFirstChild("Tag")
                if lbl then
                    lbl.Text = inst.Name .. " [" .. dist .. "m]"
                end
            end
        end
    end
end)

-- 8. Реальный Turbo SpeedHack (RenderStepped после расчётов игры) + защита от смерти при падении
Connections.Render = RunService.RenderStepped:Connect(function(dt)
    if IsUnloaded or IsMovingToBase then return end

    local char = LocalPlayer.Character
    if not char then return end

    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return end

    if Config.AntiRagdoll then
        if hum.PlatformStand then hum.PlatformStand = false end
        if hum:GetState() == Enum.HumanoidStateType.Ragdoll or hum:GetState() == Enum.HumanoidStateType.FallingDown then
            hum:ChangeState(Enum.HumanoidStateType.Running)
        end
    end

    -- Защита от смерти при падении после InfJump (ограничиваем скорость падения Y)
    local curVel = root.AssemblyLinearVelocity
    if Config.NoFallDeath and curVel.Y < -42 then
        root.AssemblyLinearVelocity = Vector3.new(curVel.X, -42, curVel.Z)
        curVel = root.AssemblyLinearVelocity
    end

    -- Режим Air Hover (удержание высоты в воздухе)
    if Config.AirHover then
        root.AssemblyLinearVelocity = Vector3.new(curVel.X, 0, curVel.Z)
        curVel = root.AssemblyLinearVelocity
    end

    -- Реальный Turbo SpeedHack (CFrame + Velocity)
    if Config.SpeedHack and not hum.Sit and not root.Anchored and hum.MoveDirection.Magnitude > 0.05 then
        local step = math.max(0, (Config.SpeedValue - 16) * dt)
        root.CFrame = root.CFrame + (hum.MoveDirection * step)
        root.AssemblyLinearVelocity = Vector3.new(
            hum.MoveDirection.X * Config.SpeedValue,
            curVel.Y,
            hum.MoveDirection.Z * Config.SpeedValue
        )
    end
end)

Connections.NoclipLoop = RunService.Stepped:Connect(function()
    if IsUnloaded or not Config.Noclip then return end
    local char = LocalPlayer.Character
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") and part.CanCollide then
            part.CanCollide = false
        end
    end
end)

-- 9. Полный Unhook
local function fullUnhook()
    if IsUnloaded then return end
    IsUnloaded = true
    IsMovingToBase = false

    for _, conn in pairs(Connections) do
        if conn then conn:Disconnect() end
    end
    table.clear(Connections)

    clearAllESP()

    if sg then
        sg:Destroy()
        sg = nil
    end
end

UnhookBtn.MouseButton1Click:Connect(fullUnhook)

